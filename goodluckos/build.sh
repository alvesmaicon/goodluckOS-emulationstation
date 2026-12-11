#!/usr/bin/env bash
# goodluckOS's EmulationStation as an App Installer app: this repository's EmulationStation built without FreeImage
# and VLC, with a curl of its own (mbedTLS inside, since goodluckOS may have no libcurl), an ffmpeg of its own for the
# video previews (goodluckOS may have none), and the files in app/ that fit it into goodluckOS.
#   goodluckos/build.sh                      the app for the console, in goodluckos/out/EmulationStation
#   goodluckos/build.sh app                  the App Installer's zips (APP_VERSION: default git describe): the full one
#                                            with the themes in data/, and the update without data/
#   goodluckos/build.sh native               the ES for this machine, in goodluckos/out/native
#   goodluckos/build.sh shot <name> "<keys>" the native ES in Xvfb on a made-up console (test/console), a screenshot at
#                                            each "|" in out/shots (keys: xdotool names, "_" waits a second; SHOT_THEME
#                                            picks the theme, SHOT_SCREEN nes-box's screen subset, SHOT_LANG the
#                                            launcher's language, as pt-BR)
#   goodluckos/build.sh closure              the libraries the console's binary needs that the rootfs in
#                                            test/rootfs-libs.txt lacks
#   goodluckos/build.sh term                 START + SELECT as appd sends it, SIGTERM to every process of the app:
#                                            during a game only the game closes, in the menu ES closes cleanly
# Runs in the goodluckos-es image (Dockerfile). The build writes into its source tree (the binary, translations), so
# it works on a copy in the es-work volume, where downloads and build trees stay too.
set -euo pipefail

HERE=$(cd "$(dirname "$0")" && pwd)
IMAGE=goodluckos-es

if [ ! -f /.dockerenv ]; then
    docker image inspect $IMAGE >/dev/null 2>&1 || docker build -t $IMAGE "$HERE"
    export APP_VERSION="${APP_VERSION:-$(git -C "$HERE" describe --tags --match 'v*' --always 2>/dev/null || echo dev)}"
    export SHOT_THEME="${SHOT_THEME:-}" SHOT_SCREEN="${SHOT_SCREEN:-}" SHOT_LANG="${SHOT_LANG:-}"
    exec docker run --rm -i -e APP_VERSION -e SHOT_THEME -e SHOT_SCREEN -e SHOT_LANG \
        -v "$(dirname "$HERE"):/repo" -v es-work:/work $IMAGE /repo/goodluckos/build.sh "$@"
fi

W=/work
G=/repo/goodluckos
OUT=$G/out
P=$OUT/EmulationStation
ARM="-O2 -march=armv7-a -mfpu=neon-vfpv4 -mfloat-abi=hard"
CURL=8.21.0
CURL_SHA=aa1b66a70eace83dc624508745646c08ae561de512ab403adffb93ac87fc72e6
FFMPEG=9.1
FFMPEG_SHA=1a4d394ae63d190a526cd052eb4415c156b5c5e2df37efab41a7de0b8fde2433
# The previews' clips in, RGBA images out (VideoPipe.cpp): MP4, MKV/WebM and AVI, H.264, MPEG-4, VP8 and VP9
FFMPEG_OPTS=(--disable-everything --disable-autodetect --disable-doc --disable-debug --disable-network --disable-ffplay
             --disable-ffprobe --disable-avdevice --enable-protocol=file,pipe --enable-demuxer=mov,matroska,avi
             --enable-decoder=h264,mpeg4,vp8,vp9 --enable-parser=h264,mpeg4video,vp8,vp9
             --enable-filter=scale,format,null,buffer,buffersink --enable-encoder=pam --enable-muxer=image2pipe)
# name, GitHub repository, commit
THEMES="es-theme-nes-box Jetup13/es-theme-nes-box 6715fa2d8330edf3cbad6af0e7d57f9dec889fe3
epic-cody CodyV59/es-theme-epic-cody-RG351V b810e33851f2df0f86e9e2570cddab3a40961f8f"
# Menu music, CC0: tracks of Komiku's "Helice Awesome Dance Adventure !!", from the Internet Archive; sha256, track
MUSIC_URL="https://archive.org/download/Komiku-HeliceAwesomeDanceAdventure"
MUSIC_ALBUM="Komiku - Helice Awesome Dance Adventure !! - "
MUSIC="e482ef324c05598ff1d4c19e88927b8a7a002e4fa72d1d37e542bca4f466b340 02 Hélice's Theme
5f4e2c3f378aff1e3d3b17bdcbcf3470826ba31da4c8038f06e9767a82f50929 04 Everything is groovy (How to move your body)
593ef3d9458febda1ba6b5ae3666b87c487a4d5f717133fb78f00b793d712e22 11 The journey begins
f02dbdd797ac3d1d1a3c2e8e0d711ab6808cb7c1b1a822af27c8200fd1b7965c 12 Road 1 Chill
0501dd6f1779e201f3de0d2a500240ee19d423be1e5014772c0203311ec1c75e 18 Little town before Big city
5ebfb352fdbfad4c3ac8181f0e8d1eacc59e5da68cabc36a253c8627f80bd56b 19 Road 3 Chill
de5239791c781540ca93f11f8d1db8c43da7b30aa18ec123d7520c03e9bb7c28 32 Pop City
66b2809850490d4acdddbcee232f7a7572e7784bc6c69e710542e9b5c7a5c3a8 42 Everything is love"
OPTS=(-DCMAKE_BUILD_TYPE=Release -DGLES2=ON -DCEC=OFF -DENABLE_PULSE=OFF -DBATOCERA=OFF -DDISABLE_KODI=ON
      -DENABLE_FREEIMAGE=OFF -DENABLE_VLC=OFF -DGOODLUCKOS=ON -DCMAKE_POLICY_VERSION_MINIMUM=3.5)
mkdir -p "$W/dl" "$OUT"

# curl with mbedTLS linked in, as a static library in $W/curl-arm
curl_arm() {
    local s=$W/curl-src b=$W/build/curl-arm
    [ -f "$W/curl-arm/lib/libcurl.a" ] && return
    if ! echo "$CURL_SHA  $W/dl/curl-$CURL.tar.xz" | sha256sum -c --quiet >/dev/null 2>&1; then
        curl -fsSL -o "$W/dl/curl-$CURL.tar.xz" https://curl.se/download/curl-$CURL.tar.xz
        echo "$CURL_SHA  $W/dl/curl-$CURL.tar.xz" | sha256sum -c --quiet
    fi
    rm -rf "$s" "$b"
    mkdir -p "$s" "$b"
    tar -xf "$W/dl/curl-$CURL.tar.xz" -C "$s" --strip-components=1
    (
        cd "$b"
        "$s/configure" --host=arm-linux-gnueabihf CFLAGS="$ARM" --prefix="$W/curl-arm" \
            --disable-shared --enable-static --with-mbedtls --with-zlib \
            --with-ca-bundle=/etc/ssl/certs/ca-certificates.crt --without-ca-path \
            --without-libpsl --without-brotli --without-zstd --without-nghttp2 --without-libidn2 --without-librtmp \
            --without-libssh2 --disable-ldap --disable-ldaps --disable-rtsp --disable-dict --disable-telnet \
            --disable-tftp --disable-pop3 --disable-imap --disable-smb --disable-smtp --disable-gopher --disable-mqtt \
            --disable-ipfs --disable-websockets --disable-manual --disable-docs --disable-ntlm \
            --disable-kerberos-auth --disable-negotiate-auth --disable-aws >/dev/null
        make -j"$(nproc)" -C lib >/dev/null
        make -C lib install >/dev/null
        make -C include install >/dev/null
    )
}

# FFmpeg's ffmpeg with only FFMPEG_OPTS, static but for glibc, in $W/build/ffmpeg-<arch>/ffmpeg: <arm|native>
ffmpeg_build() {
    local b=$W/build/ffmpeg-$1 s=$W/ffmpeg-src opts=("${FFMPEG_OPTS[@]}")
    [ "$1" = arm ] && opts+=(--enable-cross-compile --cross-prefix=arm-linux-gnueabihf- --arch=arm --target-os=linux
                             --extra-cflags="$ARM")
    [ -x "$b/ffmpeg" ] && [ "$(cat "$b/.opts" 2>/dev/null)" = "$FFMPEG ${opts[*]}" ] && return
    if ! echo "$FFMPEG_SHA  $W/dl/ffmpeg-$FFMPEG.tar.xz" | sha256sum -c --quiet >/dev/null 2>&1; then
        curl -fsSL -o "$W/dl/ffmpeg-$FFMPEG.tar.xz" https://ffmpeg.org/releases/ffmpeg-$FFMPEG.tar.xz
        echo "$FFMPEG_SHA  $W/dl/ffmpeg-$FFMPEG.tar.xz" | sha256sum -c --quiet
    fi
    if [ "$(cat "$s/.version" 2>/dev/null)" != "$FFMPEG" ]; then
        rm -rf "$s"
        mkdir -p "$s"
        tar -xf "$W/dl/ffmpeg-$FFMPEG.tar.xz" -C "$s" --strip-components=1
        echo "$FFMPEG" > "$s/.version"
    fi
    rm -rf "$b"
    mkdir -p "$b"
    (
        cd "$b"
        if ! "$s/configure" "${opts[@]}" >configure.log 2>&1; then tail -20 configure.log; exit 1; fi
        if ! make -j"$(nproc)" >make.log 2>&1; then grep -E -B2 -A8 'error' make.log | head -60; exit 1; fi
    )
    echo "$FFMPEG ${opts[*]}" > "$b/.opts"
}

# The sources as they are in /repo, built in $W/build/es-<arch>: <arch> <cmake options...>
es() {
    local a=$1 s=$W/src-$1 b=$W/build/es-$1
    shift
    mkdir -p "$s" "$b"
    rsync -a --delete --exclude=.git --exclude=/goodluckos /repo/ "$s/"
    if ! cmake -S "$s" -B "$b" "${OPTS[@]}" "$@" >"$b/cmake.log" 2>&1; then tail -30 "$b/cmake.log"; exit 1; fi
    if ! make -C "$b" -j"$(nproc)" >"$b/make.log" 2>&1; then grep -E -B2 -A8 'error|Error ' "$b/make.log" | head -80; exit 1; fi
    grep -E 'Graphics API|language support' "$b/cmake.log" || true
}

console() {
    curl_arm
    es arm -DCMAKE_TOOLCHAIN_FILE=$G/armhf.cmake -DCMAKE_C_FLAGS="$ARM" -DCMAKE_CXX_FLAGS="$ARM" \
        -DCURL_INCLUDE_DIR=$W/curl-arm/include -DCURL_LIBRARY=$W/curl-arm/lib/libcurl.a \
        -DCMAKE_CXX_STANDARD_LIBRARIES="-L/usr/lib/arm-linux-gnueabihf -l:libmbedtls.a -l:libmbedx509.a -l:libmbedcrypto.a -lz"
    local s=$W/src-arm f
    rm -rf "$P"
    mkdir -p "$P/licenses"
    arm-linux-gnueabihf-strip -o "$P/emulationstation" "$s/emulationstation"
    cp -r "$s/resources" "$P/"
    translations "$P/resources"
    cp $G/app/run.sh $G/app/gen-systems.awk $G/app/gen-ports.awk $G/app/gen-ports-gamelist.awk $G/app/es_input.cfg "$P/"
    cp -r $G/app/themes "$P/"
    [ -f $G/app/icon.png ] && cp $G/app/icon.png "$P/"
    sed "s/@VERSION@/$APP_VERSION/" $G/app/app.puppy > "$P/app.puppy"
    echo "${APP_VERSION#v}" > "$P/version.info"
    echo "EmulationStation" > "$P/about.info"
    cp /repo/LICENSE.md "$P/licenses/emulationstation.txt"
    cp /repo/opensans_license.txt "$P/licenses/open-sans.txt"
    cp /repo/ubuntu_licence.txt "$P/licenses/ubuntu-font.txt"
    cp "$W/curl-src/COPYING" "$P/licenses/curl.txt"
    ffmpeg_build arm
    arm-linux-gnueabihf-strip -o "$P/ffmpeg" "$W/build/ffmpeg-arm/ffmpeg"
    { echo "ffmpeg: FFmpeg $FFMPEG, https://ffmpeg.org/releases/ffmpeg-$FFMPEG.tar.xz, built as is with"
      echo "configure ${FFMPEG_OPTS[*]}"
      echo; cat "$W/ffmpeg-src/COPYING.LGPLv2.1"; } > "$P/licenses/ffmpeg.txt"
    cp /usr/share/doc/libmbedtls-dev/copyright "$P/licenses/mbedtls.txt"
    music
    mkdir -p "$P/music"
    cp "$W/music/"*.ogg "$P/music/"
    cat > "$P/licenses/music.txt" <<EOF
The menu music in music/: tracks 2, 4, 11, 12, 18, 19, 32 and 42 of Komiku's album "Hélice Awesome Dance
Adventure !!" (2019), dedicated to the public domain under CC0 1.0 Universal:
https://creativecommons.org/publicdomain/zero/1.0/

The album: https://freemusicarchive.org/music/Komiku/Helice_Awesome_Dance_Adventure_/
These files: https://archive.org/details/Komiku-HeliceAwesomeDanceAdventure
EOF
    echo "emulationstation: $(stat -c %s "$P/emulationstation") bytes, needs $(needed "$P/emulationstation" | tr '\n' ' ')glibc $(
        arm-linux-gnueabihf-objdump -T "$P/emulationstation" | grep -oE 'GLIBC_[0-9.]+' | sort -Vu | tail -1)"
    echo "ffmpeg: $(stat -c %s "$P/ffmpeg") bytes, needs $(needed "$P/ffmpeg" | tr '\n' ' ')"
    echo "out/EmulationStation: $(du -sh "$P" | cut -f1)"
}

# The .po files, which ES reads itself on goodluckOS: <resources dir>
translations() {
    local f
    for f in /repo/locale/lang/*/LC_MESSAGES/emulationstation2.po; do
        mkdir -p "$1/locale/lang/$(basename "$(dirname "$(dirname "$f")")")/LC_MESSAGES"
        cp "$f" "$1/locale/lang/$(basename "$(dirname "$(dirname "$f")")")/LC_MESSAGES/"
    done
}

# Each theme at its commit, unpacked once into $W/themes/<name>
themes() {
    local name repo sha
    while read -r name repo sha; do
        [ -f "$W/themes/$name/.commit" ] && [ "$(cat "$W/themes/$name/.commit")" = "$sha" ] && continue
        curl -fsSL -o "$W/dl/$name.tar.gz" "https://github.com/$repo/archive/$sha.tar.gz"
        rm -rf "$W/themes/$name"
        mkdir -p "$W/themes/$name"
        tar -xzf "$W/dl/$name.tar.gz" -C "$W/themes/$name" --strip-components=1
        echo "$sha" > "$W/themes/$name/.commit"
    done <<< "$THEMES"
}

# Each track once into $W/music, as "Komiku - <title>.ogg" (EmulationStation shows artist and title from the name)
music() {
    local sha t f
    mkdir -p "$W/music"
    while read -r sha t; do
        f="$W/music/Komiku - $(echo "${t#* }" | sed 's/é/e/g').ogg"
        echo "$sha  $f" | sha256sum -c --quiet >/dev/null 2>&1 && continue
        curl -fsSL -o "$f" "$MUSIC_URL/$(python3 -c 'import sys, urllib.parse; print(urllib.parse.quote(sys.argv[1]))' "$MUSIC_ALBUM$t.ogg")"
        echo "$sha  $f" | sha256sum -c --quiet
    done <<< "$MUSIC"
}

app() {
    console
    themes
    local z=$OUT/zip name repo sha
    rm -rf "$z" "$OUT"/EmulationStation-*.zip
    mkdir -p "$z"
    (cd "$OUT" && zip -qr "EmulationStation-$APP_VERSION-update.zip" EmulationStation)
    cp -r "$P" "$z/"
    mkdir -p "$z/EmulationStation/data/.emulationstation/themes"
    while read -r name repo sha; do
        rsync -a --exclude=.commit "$W/themes/$name/" "$z/EmulationStation/data/.emulationstation/themes/$name/"
    done <<< "$THEMES"
    (cd "$z" && zip -qr "../EmulationStation-$APP_VERSION.zip" EmulationStation)
    rm -rf "$z"
    ls -la "$OUT"/EmulationStation-*.zip | awk '{print $5, $NF}'
}

native() {
    es native
    local n=$OUT/native
    rm -rf "$n"
    mkdir -p "$n"
    cp "$W/src-native/emulationstation" "$n/"
    ffmpeg_build native
    cp "$W/build/ffmpeg-native/ffmpeg" "$n/"
}

needed() { arm-linux-gnueabihf-readelf -d "$1" | sed -n 's/.*NEEDED.*\[\(.*\)\]/\1/p'; }

# What the binary needs, directly and through other libraries, that the rootfs lacks
closure() {
    local have=$G/test/rootfs-libs.txt L=/usr/lib/arm-linux-gnueabihf todo next seen=" " missing="" l f
    console
    todo=$(needed "$P/emulationstation")
    while [ -n "$todo" ]; do
        next=""
        for l in $todo; do
            case $seen in *" $l "*) continue ;; esac
            seen="$seen$l "
            grep -qx "$l" "$have" && continue
            missing="$missing $l"
            f=$(readlink -f "$L/$l" 2>/dev/null) && [ -f "$f" ] && next="$next $(needed "$f")"
        done
        todo=$next
    done
    echo "missing from the rootfs:${missing:- none}"
    case " $(needed "$P/emulationstation" | tr '\n' ' ')" in *" libcurl"*|*" libfribidi"*)
        echo "needs a library that only the fork's rootfs has"; exit 1 ;; esac
    [ -z "$missing" ]
}

# The container as a console with the app installed: the launcher's catalog, a few games, the themes
fake_console() {
    local A=/home/player/apps/EmulationStation name repo sha
    rm -rf /home/player
    cp -r $G/test/console/. /
    (cd /home/player/roms && while read -r f; do mkdir -p "$(dirname "$f")"; head -c 1024 /dev/zero > "$f"; done < games.txt)
    mkdir -p /home/player/media/videos
    cp "/home/player/roms/snes/media/videos/Chrono Trigger.mp4" "/home/player/media/videos/Test pattern.mp4"
    mkdir -p $A/data/.emulationstation/themes
    cp -r $G/app/. $A/
    cp "$OUT/native/emulationstation" "$OUT/native/ffmpeg" $A/
    echo "${APP_VERSION#v}" > $A/version.info
    echo "EmulationStation" > $A/about.info
    cp -r "$W/src-native/resources" $A/
    translations $A/resources
    while read -r name repo sha; do
        ln -s "$W/themes/$name" "$A/data/.emulationstation/themes/$name"
    done <<< "$THEMES"
}

shot() {
    local name=$1 keys=$2 n=0 k A=/home/player/apps/EmulationStation
    native
    themes
    fake_console
    [ -n "$SHOT_LANG" ] && printf 'language=%s\n' "$SHOT_LANG" > /home/player/.config/puppy/settings
    if [ -n "$SHOT_THEME" ]; then
        cat > $A/data/.emulationstation/es_settings.cfg <<EOF
<?xml version="1.0"?>
<config>
  <string name="Language" value="$(echo "${SHOT_LANG:-en_US}" | tr - _)" />
  <string name="ThemeSet" value="$SHOT_THEME" />
  <string name="subset.Emulationstation Screen" value="${SHOT_SCREEN:-4:3}" />
  <bool name="ShowNetworkIndicator" value="false" />
  <bool name="DrawClock" value="false" />
</config>
EOF
    fi
    mkdir -p "$OUT/shots"
    Xvfb :99 -screen 0 640x480x24 -nolisten tcp >/dev/null 2>&1 &
    local X=$!
    sleep 1
    (cd $A && DISPLAY=:99 SDL_VIDEODRIVER=x11 SDL_AUDIODRIVER=dummy HOME=/home/player sh run.sh >/tmp/es.out 2>&1) &
    sleep 9
    for k in $keys; do
        if [ "$k" = "|" ]; then
            n=$((n + 1)); sleep 0.6
            DISPLAY=:99 xwd -root -silent | convert xwd:- "$OUT/shots/$name-$n.png"; echo "out/shots/$name-$n.png"
        elif [ "$k" = "_" ]; then sleep 1
        else DISPLAY=:99 xdotool key "$k"; sleep 0.8; fi
    done
    ps -o rss=,comm= -C emulationstation,ffmpeg || echo "NOT RUNNING"
    kill -TERM "$(ps -o pid= -C emulationstation | head -1)" 2>/dev/null || true
    sleep 2
    kill $X 2>/dev/null || true
    grep -E 'ERROR|WARN' $A/data/.emulationstation/es_log.txt 2>/dev/null | grep -v 'could not find' | cut -c1-200 | head -20 || true
}

# A check of term: prints "ok <what>" or "FAIL <what>", counting failures in $failed
check() {
    if eval "$1"; then echo "ok $2"; else echo "FAIL $2"; failed=$((failed + 1)); fi
}

term() {
    local A=/home/player/apps/EmulationStation es failed=0
    native
    themes
    fake_console
    mkdir -p /home/player/roms/test/media
    : > /home/player/roms/test/Game.bin
    # a video playing when the game starts: ES waits for every child after a game, so its ffmpeg must be gone by then
    cp "/home/player/roms/snes/media/videos/Chrono Trigger.mp4" /home/player/roms/test/media/Game.mp4
    printf '<?xml version="1.0"?>\n<gameList><game><path>./Game.bin</path><name>Game</name><video>./media/Game.mp4</video></game></gameList>\n' \
        > /home/player/roms/test/gamelist.xml
    # a game that takes 2 s to close, as RetroArch saving; game-end tells whether ES came back before it closed
    cat > /home/player/roms/test/game.sh <<'EOF'
touch /tmp/game-alive
trap 'sleep 2; rm -f /tmp/game-alive; exit 0' TERM
sleep 30 & wait
rm -f /tmp/game-alive
EOF
    mkdir -p $A/data/.emulationstation/scripts/game-end
    printf '#!/bin/sh\n[ -e /tmp/game-alive ] && echo early > /tmp/es-back || echo after > /tmp/es-back\n' \
        > $A/data/.emulationstation/scripts/game-end/check.sh
    chmod +x $A/data/.emulationstation/scripts/game-end/check.sh
    rm -f /tmp/game-alive /tmp/es-back
    printf '[ARCHIVE]\nNAME=Test\nCOMMAND=sh /home/player/roms/test/game.sh %%s\nENTRY_DIRECTORIES=/home/player/roms/test\nENTRY_EXTENSIONS=bin\n' \
        >> /home/player/apps.puppy
    cat > $A/data/.emulationstation/es_settings.cfg <<EOF
<?xml version="1.0"?>
<config>
  <string name="StartupSystem" value="test" />
  <bool name="StartupOnGameList" value="true" />
</config>
EOF
    Xvfb :99 -screen 0 640x480x24 -nolisten tcp >/dev/null 2>&1 &
    local X=$!
    sleep 1
    # appd's app group as a process group of its own
    (set +e; cd $A; DISPLAY=:99 SDL_VIDEODRIVER=x11 SDL_AUDIODRIVER=dummy HOME=/home/player setsid sh run.sh >/tmp/es.out 2>&1
        echo $? > /tmp/es.exit) &
    sleep 9
    es=$(ps -o pid= -C emulationstation | head -1 | tr -d ' ')
    check 'ps -C ffmpeg >/dev/null' "the game's video plays"
    DISPLAY=:99 xdotool key Escape
    sleep 3
    check '[ -e /tmp/game-alive ]' "the game starts"
    check '! ps -C ffmpeg >/dev/null' "and the video's ffmpeg is gone"
    kill -TERM -- "-$es"
    sleep 4
    check '[ ! -e /tmp/game-alive ]' "START + SELECT closes the game"
    check 'ps -p "$es" >/dev/null' "and ES stays"
    check '[ "$(cat /tmp/es-back 2>/dev/null)" = after ]' "and comes back only after the game closed"
    kill -TERM -- "-$es"
    sleep 4
    check '! ps -p "$es" >/dev/null' "START + SELECT in the menu closes ES"
    check '[ "$(cat /tmp/es.exit 2>/dev/null)" = 0 ]' "cleanly"
    kill $X 2>/dev/null || true
    return $((failed > 0))
}

case "${1:-}" in
    "") console ;;
    app) app ;;
    native) native ;;
    shot) [ $# -eq 3 ] || { echo "usage: goodluckos/build.sh shot <name> \"<keys>\""; exit 2; }; shot "$2" "$3" ;;
    closure) closure ;;
    term) term ;;
    *) sed -n '2,17p' "$0"; exit 2 ;;
esac
