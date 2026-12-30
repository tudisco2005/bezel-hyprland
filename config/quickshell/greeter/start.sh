#!/bin/sh
# Started by greetd. First the graphical login; if Hyprland or the greeter can't start (no login within a few
# seconds of a crash), a plain text login takes over: it works without graphics and lists every installed desktop,
# so GNOME can be started even when Hyprland is broken.
dir=/tmp/quickshell-greeter
mkdir -p "$dir"
rm -f "$dir/launched"
began=$(date +%s)
start-hyprland -- -c /etc/quickshell-greeter/hyprland.lua
[ -e "$dir/launched" ] && exit 0                       # logged in
[ $(( $(date +%s) - began )) -gt 20 ] && exit 0        # it did work for a while: greetd starts it again
if command -v tuigreet >/dev/null; then
    exec tuigreet --time --asterisks --sessions /usr/share/wayland-sessions --cmd start-hyprland \
        --greeting "The graphical login did not start. F3: choose the desktop (e.g. GNOME)"
fi
exec agreety --cmd start-hyprland
