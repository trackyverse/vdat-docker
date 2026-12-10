FROM alpine:3.25

# https://specs.opencontainers.org/image-spec/annotations/
LABEL \
    org.opencontainers.image.authors="Michael O'Brien <obrien@umces.edu>; Benjamin Hlina <benjamin.hlina@gmail.com>" \
    org.opencontainers.image.vendor="Trackyverse" \
    org.opencontainers.image.version="0.1.1" \
    org.opencontainers.image.source="https://github.com/trackyverse/vdat-docker" \
    org.opencontainers.image.licenses="CC0-1.0"

# Set environment variables for Wine.
# 1) Turn off debugging messages
# 2) Use an explicit Wine prefix
# 3) Disable DLLS (stop Wine from asking to install .NET frameworks)
ENV WINEDEBUG=-all \
    WINEPREFIX=/wineprefix \
    WINEDLLOVERRIDES="mscoree,mshtml="

WORKDIR /data

RUN apk add --no-cache wine msitools && \
    wineboot --init && \
    wineserver -w && \
    rm -rf /usr/share/man /usr/share/doc /var/cache/apk/* /tmp/*