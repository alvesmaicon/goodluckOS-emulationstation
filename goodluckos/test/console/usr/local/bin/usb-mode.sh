#!/bin/sh
# usb-mode.sh get|files|network: a stand-in for the fork's, which restarts the USB gadget
case "$1" in
    get) [ "$(cat /etc/player-flags/usb-mode 2>/dev/null)" = network ] && echo network || echo files ;;
    files|network) echo "$1" > /etc/player-flags/usb-mode ;;
    *) echo "usage: $0 get|files|network" >&2; exit 2 ;;
esac
