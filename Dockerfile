FROM debian:bookworm

ARG aptsmith_VERSION
ARG BUILD_VERSION
ARG FULL_VERSION
ARG ARCH
ARG EXTRA_DEPENDS
ARG APTSMITH_RELEASE

RUN mkdir -p /output/usr/bin \
    /output/usr/share/doc/aptsmith/examples \
    /output/DEBIAN

COPY ${APTSMITH_RELEASE}/aptsmith /output/usr/bin/
COPY ${APTSMITH_RELEASE}/CHANGELOG.md /output/usr/share/doc/aptsmith/changelog
COPY ${APTSMITH_RELEASE}/real-compare.sh /output/usr/share/doc/aptsmith/examples/
COPY output/DEBIAN/control /output/DEBIAN/
COPY output/DEBIAN/postinst /output/DEBIAN/postinst
COPY output/copyright /output/usr/share/doc/aptsmith/
COPY output/changelog.Debian /output/usr/share/doc/aptsmith/
COPY output/README.md /output/usr/share/doc/aptsmith/

RUN sed -i "s/FULL_VERSION/${FULL_VERSION%_*}/" /output/usr/share/doc/aptsmith/changelog.Debian \
 && gzip -9n /output/usr/share/doc/aptsmith/changelog.Debian /output/usr/share/doc/aptsmith/changelog
RUN sed -i "s/aptsmith_VERSION/$aptsmith_VERSION/" /output/DEBIAN/control \
 && sed -i "s/BUILD_VERSION/$BUILD_VERSION/" /output/DEBIAN/control \
 && sed -i "s/SUPPORTED_ARCHITECTURES/$ARCH/" /output/DEBIAN/control \
 && sed -i "s/EXTRA_DEPENDS/$EXTRA_DEPENDS/" /output/DEBIAN/control

# Host umask leaks through COPY (trap 33): normalise the modes.
RUN chmod 755 /output/usr/bin/aptsmith /output/DEBIAN/postinst \
 && find /output/usr/share -type f -exec chmod 644 {} + \
 && find /output -type d -exec chmod 755 {} + \
 && chmod 644 /output/DEBIAN/control

RUN dpkg-deb --root-owner-group -Zxz --build /output /aptsmith_${FULL_VERSION}.deb
