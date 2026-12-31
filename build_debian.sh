#!/bin/bash
# Build the aptsmith binary packages (.deb), one per architecture for every
# suite, from upstream's release tarballs.
#
# Upstream's Linux builds are static Rust binaries (no libc dependency), so
# one package per architecture installs and runs on every suite. The one
# exception is s390x, linked against glibc 2.17 (older than every suite), so
# it alone gets "libc6 (>= 2.17)". Each tarball is checked against the
# .sha256 file upstream publishes next to it.
#
# Produces: aptsmith_<ver>-<build>~griffo_<arch>.deb
#
# Usage: ./build_debian.sh <aptsmith_version> <build_version> [<arch>|all]
set -euo pipefail

aptsmith_VERSION="${1:-}"
BUILD_VERSION="${2:-}"
ARCH="${3:-all}"

# The architectures upstream publishes. To add one, add it here, to
# get_upstream_arch, to ARCHES in debian/rules and Architecture: in
# debian/control, to the choices and smoke matrix in release.yml and to the
# asset check in check-upstream.yml.
ARCHES="amd64 arm64 armhf i386 loong64 ppc64el riscv64 s390x"

if [ -z "$aptsmith_VERSION" ] || [ -z "$BUILD_VERSION" ]; then
    echo "Usage: $0 <aptsmith_version> <build_version> [architecture]" >&2
    echo "Example: $0 1.2.0 1 all" >&2
    echo "Supported architectures: $ARCHES, all" >&2
    exit 1
fi

# Debian architecture -> upstream asset arch (aptsmith-<ver>-linux-<x>.tar.gz)
get_upstream_arch() {
    case "$1" in
        amd64|arm64|armhf|i386|loong64|ppc64el|riscv64|s390x) echo "$1" ;;
        *) echo "" ;;
    esac
}

# Download aptsmith-<ver>-linux-<x>.tar.gz, check its .sha256 and unpack it
# (nested: aptsmith-<ver>-linux-<x>/{aptsmith,README.md,CHANGELOG.md,LICENSE,
# real-compare.sh}) into aptsmith-linux-<arch>/.
fetch() {
    local arch=$1 up dir asset url
    up=$(get_upstream_arch "$arch")
    dir="aptsmith-linux-${arch}"
    asset="aptsmith-${aptsmith_VERSION}-linux-${up}.tar.gz"
    url="https://github.com/dariogriffo/aptsmith/releases/download/v${aptsmith_VERSION}"
    rm -rf "$dir" && mkdir "$dir"
    if ! wget -q "$url/$asset" -O "$dir/$asset" || ! wget -q "$url/$asset.sha256" -O "$dir/$asset.sha256"; then
        echo "❌ Failed to download $asset" >&2
        return 1
    fi
    (cd "$dir" && sha256sum -c --quiet "$asset.sha256")
    tar -xzf "$dir/$asset" -C "$dir" --strip-components=1
    rm -f "$dir/$asset" "$dir/$asset.sha256"
    if [ ! -f "$dir/aptsmith" ]; then
        echo "❌ Unexpected tarball layout: aptsmith not found in $asset" >&2
        return 1
    fi
}

build_architecture() {
    local build_arch=$1
    local dir="aptsmith-linux-${build_arch}"
    if [ -z "$(get_upstream_arch "$build_arch")" ]; then
        echo "❌ Unsupported architecture: $build_arch (aptsmith-debian ships $ARCHES)" >&2
        return 1
    fi

    echo "Building for architecture: $build_arch"
    fetch "$build_arch"

    # One package for every suite; ~griffo keeps it below a distro's own build.
    FULL_VERSION="${aptsmith_VERSION}-${BUILD_VERSION}~griffo_${build_arch}"
    echo "  Building $FULL_VERSION"

    # s390x is the only dynamically linked build (see the top of this file).
    local extra_depends=""
    [ "$build_arch" = s390x ] && extra_depends=", libc6 (>= 2.17)"

    docker build . -t "aptsmith-$build_arch" \
        --build-arg aptsmith_VERSION="$aptsmith_VERSION" \
        --build-arg BUILD_VERSION="$BUILD_VERSION" \
        --build-arg FULL_VERSION="$FULL_VERSION" \
        --build-arg ARCH="$build_arch" \
        --build-arg EXTRA_DEPENDS="$extra_depends" \
        --build-arg APTSMITH_RELEASE="$dir"

    id="$(docker create "aptsmith-$build_arch")"
    docker cp "$id:/aptsmith_$FULL_VERSION.deb" - > "./aptsmith_$FULL_VERSION.deb"
    docker rm "$id" > /dev/null
    # docker cp streams a tar; unpacking it leaves the real .deb in place (trap 5)
    tar -xf "./aptsmith_$FULL_VERSION.deb"

    rm -rf "$dir"
    echo "✅ Successfully built for $build_arch"
}

if [ "$ARCH" = "all" ]; then
    for build_arch in $ARCHES; do
        echo "==========================================="
        echo "Building for architecture: $build_arch"
        echo "==========================================="
        build_architecture "$build_arch"
        echo ""
    done
    echo "🎉 All architectures built successfully!"
    ls -la aptsmith_*.deb
else
    build_architecture "$ARCH"
fi
