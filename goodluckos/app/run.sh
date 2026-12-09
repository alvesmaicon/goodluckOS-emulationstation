#!/bin/sh
# EmulationStation with goodluckOS's own systems: es_systems.cfg comes from the launcher's catalog at each start
D=$PWD/data
mkdir -p "$D/.emulationstation"
awk -f gen-systems.awk /usr/share/puppy/apps.puppy /home/player/apps.puppy 2>/dev/null > "$D/.emulationstation/es_systems.cfg"
[ -f "$D/.emulationstation/es_input.cfg" ] || cp es_input.cfg "$D/.emulationstation/"
exec ./emulationstation --home "$D" --no-splash "$@"
