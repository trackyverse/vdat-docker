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
# 4) Use 64-bit Wine only
ENV WINEDEBUG=-all \
    WINEPREFIX=/wineprefix \
    WINEDLLOVERRIDES="mscoree,mshtml,winemenubuilder.exe=" \
    WINEARCH=win64

WORKDIR /data

RUN apk add --no-cache wine msitools binutils && \
    wineboot --init && \
    wineserver -w && \
    # Remove 32-bit Wine files
    rm -rf /usr/lib/wine/i386-windows \
           /usr/lib/wine/i386-unix \
           /wineprefix/drive_c/windows/syswow64 \
           /wineprefix/drive_c/windows/resources/themes \
           /wineprefix/drive_c/windows/winsxs/x86_* && \
    # Remove graphics, audio, browser, and GUI DLLs
    find /usr/lib/wine /wineprefix -type f \( \
        -name "d3d*.dll" -o \
        -name "wined3d*.dll" -o \
        -name "dxgi.dll" -o \
        -name "opengl32.dll" -o \
        -name "vulkan*.dll" -o \
        -name "winevulkan.*" -o \
        -name "winegstreamer.*" -o \
        -name "mshtml.*" -o \
        -name "jscript.dll" -o \
        -name "vbscript.dll" -o \
        -name "winex11.*" -o \
        -name "winewayland.*" -o \
        -name "winealsa.*" -o \
        -name "winepulse.*" -o \
        -name "wineps.*" -o \
        -name "sane.ds" -o \
        -name "gphoto2.ds" \
    \) -delete && \
    # Hardlink identical files between /usr/lib/wine and /wineprefix (pure BusyBox)
    find /usr/lib/wine/x86_64-windows /wineprefix -type f -exec sha256sum {} + | \
        awk '{h=$1; $1=""; f=substr($0,2); if (h in seen) system("ln -f \"" seen[h] "\" \"" f "\""); else seen[h]=f}' && \
    # Strip debug symbols
    strip --strip-unneeded /usr/lib/wine/x86_64-unix/*.so 2>/dev/null || true && \
    # Remove binutils and unused 3D/media shared libraries
    apk del --no-cache binutils && \
    rm -rf /usr/lib/libLLVM* \
           /usr/lib/libgallium* \
           /usr/lib/libSPIRV* \
           /usr/lib/dri \
           /usr/lib/gstreamer-1.0 \
           /usr/lib/libgst* \
           /usr/lib/libasound* \
           /usr/lib/libpulse* \
           /usr/share/X11 \
           /usr/share/vulkan \
           /usr/share/glvnd \
           /usr/share/wine/fonts \
           /usr/share/man \
           /usr/share/doc \
           /var/cache/apk/* \
           /tmp/*