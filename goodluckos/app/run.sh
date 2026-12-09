#!/bin/sh
# EmulationStation with goodluckOS's own systems: es_systems.cfg comes from the launcher's catalog at each start
D=$PWD/data
E=$D/.emulationstation
mkdir -p "$E"
awk -f gen-systems.awk /usr/share/puppy/apps.puppy /home/player/apps.puppy 2>/dev/null > "$E/es_systems.cfg"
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
