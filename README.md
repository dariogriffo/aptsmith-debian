![GitHub Release](https://img.shields.io/github/v/release/dariogriffo/aptsmith-debian)
![GitHub Release Date](https://img.shields.io/github/release-date/dariogriffo/aptsmith-debian)

<img src="aptsmith-logo.svg" alt="aptsmith" width="210" align="right">

# aptsmith for Debian and Ubuntu

This repository contains build scripts that produce Debian and Ubuntu
packages (`.deb`) of the latest [aptsmith](https://github.com/dariogriffo/aptsmith)
release, hosted at [deb.griffo.io](https://deb.griffo.io).

aptsmith builds and signs an apt repository: a fast replacement for the
reprepro steps that do it. It reads the same `conf/`, keeps the same layout
(`conf/`, `db/`, `dists/`, `pool/`), accepts the same commands and flags
(`includedeb`, `includedsc`, `export`, `list`, `listfilter`, `removesrc`,
`removematched`, `pull`) and publishes identical `dists/` and `pool/`. It
is what builds and signs deb.griffo.io: a full rebuild of the mirror takes
193 s, against reprepro's 1721 s.

```sh
aptsmith -b /srv/repo import --dry-run   # take over a reprepro tree, read-only check
aptsmith -b /srv/repo import
aptsmith -b /srv/repo includedeb trixie ./tool_1.0-1_amd64.deb
```

Supported suites: Debian **bookworm, trixie, forky, sid** and Ubuntu **jammy,
noble, questing, resolute, stonking**. Architectures: **amd64, arm64, armhf,
i386, loong64, ppc64el, riscv64 and s390x**, every Linux build upstream
publishes. armel is not built (upstream has no build for it).

## How it is built

- **Upstream's release binary, repackaged.** One `.deb` per architecture
  for every suite, versioned `<version>-<build>~griffo`, from upstream's
  `aptsmith-<version>-linux-<arch>.tar.gz`, checked against the `.sha256`
  file upstream publishes next to it. Every build is a static Rust binary
  except s390x, which links glibc 2.17 (older than every suite) and so
  depends on `libc6 (>= 2.17)`.
- **Depends: `gpg`, `gpgv`.** aptsmith signs with the `SignWith:` key from
  `conf/distributions` through `gpg`, and checks signatures with `gpgv`.
- **Docs**: upstream's changelog, and its `real-compare.sh` (compares
  reprepro and aptsmith on copies of a real repository) in
  `/usr/share/doc/aptsmith/examples/`. Upstream ships no man page and no
  completions.
- **Tested before release**: every architecture is installed on jammy,
  bookworm, resolute and sid, builds and signs a small repository with a
  throwaway key, checks the signatures with `gpgv`, and apt installs a
  package from it. Foreign architectures run under QEMU, in the suite's own
  image where one exists; otherwise (loong64, which has no images; i386,
  whose containers have no DNS on GitHub's runners; riscv64 on bookworm) as
  a foreign architecture in the amd64 image. s390x skips bookworm, which has
  no s390x image.

## Install / Update

### The Debian way (apt)

```sh
sudo install -d -m 0755 /etc/apt/keyrings
curl -fsSL https://deb.griffo.io/EA0F721D231FDD3A0A17B9AC7808B4DD62C41256.asc | sudo gpg --dearmor --yes -o /etc/apt/keyrings/deb.griffo.io.gpg
echo "deb [signed-by=/etc/apt/keyrings/deb.griffo.io.gpg] https://deb.griffo.io/apt $(lsb_release -sc 2>/dev/null) main" | sudo tee /etc/apt/sources.list.d/deb.griffo.io.list
sudo apt update
sudo apt install aptsmith
```

### Manual installation

1. Download the `.deb` for your architecture from the
   [Releases](https://github.com/dariogriffo/aptsmith-debian/releases) page.
2. Install it:

```sh
sudo apt install ./aptsmith_*.deb
```

## Building locally

Requires Docker and `dpkg-dev`:

```sh
./build_debian.sh 1.2.0 1 all   # -> aptsmith_1.2.0-1~griffo_<arch>.deb, 8 arches
./build_src.sh    1.2.0 1       # -> *.dsc / *.orig.tar.gz / *.debian.tar.xz
```

## How releases work

A scheduled workflow (`check-upstream.yml`) compares the latest aptsmith
release with the latest release published here and, once upstream's Linux
tarballs are attached, dispatches `release.yml`. That validates the upstream
licence (MIT), builds the packages and the source package, smoke-tests them
and publishes a GitHub Release tagged `<version>+<build>`.

## Disclaimer

- This repo is only for the Debian packaging. For aptsmith itself, see
  [dariogriffo/aptsmith](https://github.com/dariogriffo/aptsmith).
- Inspired by the packaging approach of
  [neovim-debian](https://github.com/dariogriffo/neovim-debian).
