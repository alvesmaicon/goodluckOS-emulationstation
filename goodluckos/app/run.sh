#!/bin/sh
# EmulationStation with goodluckOS's own systems: es_systems.cfg comes from the launcher's catalog at each start
D=$PWD/data
E=$D/.emulationstation
mkdir -p "$E"

# The launcher's Games tab as a Ports system: a launcher script each, in the files the launcher reads (HOME's
# apps only where it lists them), and a gamelist with the scraper's names and pictures and ES's play counts
ports() {
    P=$D/ports T=/tmp/es-ports
    rm -rf "$T"; mkdir -p "$T" "$P" || return 1
    set --
    for f in /usr/share/puppy/apps.puppy /home/player/apps.puppy; do [ -f "$f" ] && set -- "$@" "$f"; done
    if grep -qs share/applications /usr/bin/puppy; then
        for f in /home/player/.local/share/applications/*.puppy; do [ -f "$f" ] && set -- "$@" "$f"; done
    fi
    if grep -qs app.puppy /usr/bin/puppy; then
        for f in /home/player/apps/*/app.puppy; do [ -f "$f" ] && set -- "$@" "$f"; done
    fi
    code=$(sed -n 's/^language=//p' /home/player/.config/puppy/settings 2>/dev/null)
    awk -v out="$T" -v lang="$(echo "$code" | tr a-z A-Z)" -f gen-ports.awk "$@" /dev/null > "$T/list" || return 1
    G=/home/player/ports old=$P/gamelist.xml scraped=$G/gamelist.xml local=$G/gamelist.$code.xml
    [ -f "$old" ] || old=/dev/null
    [ -f "$scraped" ] || scraped=/dev/null
    [ -f "$local" ] || local=$G/gamelist.${code%%-*}.xml
    case $code in ""|en*) local=/dev/null ;; *) [ -f "$local" ] || local=/dev/null ;; esac
    awk -v media=$G -v old="$old" -v scraped="$scraped" -v local="$local" -f gen-ports-gamelist.awk \
        "$T/list" "$old" "$scraped" "$local" > "$T/gamelist.xml" || return 1
    rm "$T/list"
    # Only what changed is written, and what went from the tab goes from the folder
    for f in "$P"/*; do [ -e "$f" ] && [ ! -e "$T/${f##*/}" ] && rm -f "$f"; done
    for f in "$T"/*; do cmp -s "$f" "$P/${f##*/}" || cp "$f" "$P/"; done
    rm -rf "$T"
    ls "$P"/*.sh >/dev/null 2>&1
}
systems() {
    set --
    for f in /usr/share/puppy/apps.puppy /home/player/apps.puppy; do [ -f "$f" ] && set -- "$@" "$f"; done
    t=$(sed -n 's/.*name="ThemeSet" value="\([^"]*\)".*/\1/p' "$E/es_settings.cfg" 2>/dev/null)
    t=${t:-es-theme-nes-box}
    awk -v ports="$ports" -v folders="$(ls "$E/themes/$t" "themes/$t" 2>/dev/null)" -f gen-systems.awk \
        "$@" /dev/null > "$E/es_systems.cfg"
}
ports && ports=$D/ports || ports=
systems
[ -f "$E/es_input.cfg" ] || cp es_input.cfg "$E/"

# The first start: the launcher's language and confirm button, nes-box at 4:3, the volume control (and ES's popup
# where goodluckOS has no overlay to show it), fades, power saving
if [ ! -f "$E/es_settings.cfg" ]; then
    lang=$(sed -n 's/^language=//p' /home/player/.config/puppy/settings 2>/dev/null | tr - _)
    mixer=Headphone
    amixer -c 0 sget Headphone >/dev/null 2>&1 || mixer=Master
    theme=
    [ -d "$E/themes/es-theme-nes-box" ] && theme=es-theme-nes-box
    invert=true
    grep -qx confirm=b /home/player/.config/puppy/settings 2>/dev/null && invert=false
    popup=false
    [ -x /usr/local/bin/osd-notify.sh ] || popup=true
    cat > "$E/es_settings.cfg" <<EOF
<?xml version="1.0"?>
<config>
  <string name="Language" value="${lang:-en_US}" />
  <string name="ThemeSet" value="$theme" />
  <string name="subset.Emulationstation Screen" value="4:3" />
  <string name="AudioCard" value="hw:0" />
  <string name="AudioDevice" value="$mixer" />
  <bool name="ShowNetworkIndicator" value="false" />
  <bool name="DrawClock" value="false" />
  <string name="TransitionStyle" value="fade" />
  <string name="PowerSaverMode" value="enhanced" />
  <bool name="InvertButtons" value="$invert" />
  <bool name="VolumePopup" value="$popup" />
</config>
EOF
fi

exec ./emulationstation --home "$D" --no-splash "$@"
