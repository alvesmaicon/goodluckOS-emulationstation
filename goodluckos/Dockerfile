# The build image: Debian with the armhf cross compiler and the libraries goodluckOS has (SDL2, SDL2_mixer, freetype,
# ALSA, udev, GLES), mbedTLS for a curl of the app's own, and Xvfb for screenshots of the native build. Native on amd64
# and arm64 hosts (Apple Silicon under Colima).
FROM debian:trixie

RUN dpkg --add-architecture armhf && apt-get update && apt-get install -y --no-install-recommends \
    build-essential crossbuild-essential-armhf cmake pkg-config ca-certificates curl git file xz-utils zip unzip \
    rsync python3 gettext rapidjson-dev \
    libsdl2-dev:armhf libsdl2-mixer-dev:armhf libfreetype-dev:armhf libgles-dev:armhf libegl-dev:armhf \
    libasound2-dev:armhf libudev-dev:armhf zlib1g-dev:armhf libmbedtls-dev:armhf \
    libsdl2-dev libsdl2-mixer-dev libfreetype-dev libgles-dev libegl-dev libasound2-dev libudev-dev \
    libcurl4-openssl-dev libgl1-mesa-dri libegl1 libgles2 \
    xvfb xdotool imagemagick x11-apps \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /repo
