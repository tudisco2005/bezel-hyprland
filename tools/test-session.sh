#!/usr/bin/env bash
# A second Hyprland with this copy of the theme, to try a change without touching your session: it runs inside an invisible
# 1920x1080 screen, with a home, a D-Bus and settings of its own. See docs/MANUTENZIONE.md.
#
#   tools/test-session.sh up                 start it (again: from scratch)
#   tools/test-session.sh run '<commands>'   run bash commands in it, with these helpers:
#        shot NAME        screenshot into /tmp/bezel-test/NAME.png
#        ipc ...          quickshell ipc call ...
#        press "SUPER + F"   what that shortcut does (names as in hypr/bezel/binds.lua)
#        win CLASS        open an empty window with that class
#        pointer ...      mouse: to X Y | jump X Y (at once) | click | rclick | down | up | wheel N | hwheel N | wait MS
#        warn             warnings and errors of the shell
#   tools/test-session.sh reload             copy quickshell/ again and restart only the shell
#   tools/test-session.sh down               close it and delete everything
#
# Needs mutter (it comes with GNOME), gcc and wayland-scanner. Not isolated: sound, network and the clipboard thumbnails.
set -uo pipefail
repo=$(cd "$(dirname "$0")/.." && pwd); T=/tmp/bezel-test; H=$T/home

theirs() {  # processes of the test session: the ones with its home
    local p
    for p in $(pgrep -u "$(id -u)" .); do tr '\0' '\n' < "/proc/$p/environ" 2>/dev/null | grep -qx "HOME=$H" && echo "$p"; done 2>/dev/null
}
down() {
    local p; p=$(theirs); [ -z "$p" ] || kill $p 2>/dev/null; sleep 1
    p=$(theirs); [ -z "$p" ] || kill -9 $p 2>/dev/null
    for d in "$XDG_RUNTIME_DIR"/hypr/*/; do [ -d "$d" ] && ! kill -0 "$(head -1 "$d/hyprland.lock" 2>/dev/null)" 2>/dev/null && rm -rf "$d"; done
    rm -rf "$T"
}
copy_shell() { mkdir -p "$H/.config/quickshell"; rm -rf "$H/.config/quickshell"; cp -r "$repo/config/quickshell" "$H/.config/"; }

up() {
    down; mkdir -p "$H/.config" "$H/.local/state" "$H/Pictures/Wallpapers"
    cp -r "$repo"/config/{hypr,kitty,fastfetch,starship.toml,nucleus-shell,btop,yazi,gtk-3.0,gtk-4.0,Kvantum} "$H/.config/"; copy_shell
    cp -r "$repo/config/quickshell/defaults/mountains" "$H/Pictures/Wallpapers/"; cp "$repo/config/quickshell/defaults/default.jpg" "$H/Pictures/Wallpapers/nucleus.webp"
    grep -rlE '@(HOME|CONFIG)@' "$H/.config" | xargs -r sed -i "s|@HOME@|$H|g; s|@CONFIG@|$H/.config|g"
    sed -i 's/"@SCALE@"/1/; s/@KB_LAYOUT@/it,us/; s/@KB_VARIANT@/,/' "$H/.config/hypr/hyprland.lua"
    sed -i '/exec_cmd("hypridle")/d' "$H/.config/hypr/bezel/autostart.lua"
    # PRESS("SUPER + F") does what the shortcut does: no keys are sent, they could reach the real session
    { cat <<'L'
BINDS = {}
local bind = hl.bind
hl.bind = function(k, a, o) BINDS[k] = a; return bind(k, a, o) end
function PRESS(k) local a = BINDS[k]; if a == nil then error("no shortcut " .. k) end; if type(a) == "function" then a() else hl.dispatch(a) end end
L
      cat "$H/.config/hypr/hyprland.lua"; } > "$T/h.lua" && mv "$T/h.lua" "$H/.config/hypr/hyprland.lua"
    cat > "$T/env.sh" <<X
export HOME=$H XDG_CONFIG_HOME=$H/.config XDG_STATE_HOME=$H/.local/state XDG_CACHE_HOME=$H/.cache XDG_DATA_HOME=$H/.local/share
export XDG_RUNTIME_DIR=$XDG_RUNTIME_DIR XDG_CURRENT_DESKTOP=Hyprland LIBGL_ALWAYS_SOFTWARE=1 BEZEL_TEST=1
unset DISPLAY; cd $H
X
    cat >> "$T/env.sh" <<'X'
if [ -z "${BEZEL_BOOT:-}" ]; then
    pid=
    for d in "$XDG_RUNTIME_DIR"/hypr/*/; do
        p=$(head -1 "$d/hyprland.lock" 2>/dev/null); tr '\0' '\n' < "/proc/$p/environ" 2>/dev/null | grep -qx BEZEL_TEST=1 || continue
        pid=$p; export HYPRLAND_INSTANCE_SIGNATURE=$(basename "$d") WAYLAND_DISPLAY=$(sed -n 2p "$d/hyprland.lock")
        export DBUS_SESSION_BUS_ADDRESS=$(tr '\0' '\n' < "/proc/$p/environ" | sed -n 's/^DBUS_SESSION_BUS_ADDRESS=//p')
    done
    [ -n "$pid" ] || { echo "the test session is not running: tools/test-session.sh up"; exit 9; }
fi
press() { local r; r=$(hyprctl eval "PRESS(\"$1\")" 2>&1); [ "$r" = ok ] || echo "press $1: $r"; }
ipc() { quickshell ipc call "$@"; }
shot() { timeout 8 grim -t png "/tmp/bezel-test/$1.png"; }
pointer() { (cd /tmp/bezel-test && ./pointer "$@"); }
win() { (setsid kitty --class "$1" sh -c 'sleep 900' >/dev/null 2>&1 </dev/null &); sleep 1.5; }
warn() { quickshell log 2>&1 | grep -E 'WARN|ERROR' | grep -vE 'bluez|built against|textinput|portal' | sed 's/^.*\(WARN\|ERROR\)/\1/' | sort | uniq -c; }
X
    (cd "$repo/tools/test-session" && wayland-scanner client-header pointer.xml "$T/pointer.h" && wayland-scanner private-code pointer.xml "$T/pointer-code.c" \
        && gcc -I"$T" -o "$T/pointer" pointer.c "$T/pointer-code.c" -lwayland-client -lm) || echo "no mouse: gcc or wayland-scanner missing"
    ( export BEZEL_BOOT=1; . "$T/env.sh"; unset HYPRLAND_INSTANCE_SIGNATURE BEZEL_BOOT
      setsid dbus-run-session -- bash -c "env -u WAYLAND_DISPLAY mutter --headless --wayland --no-x11 --wayland-display wl-bezel-test --virtual-monitor 1920x1080 >$T/mutter.log 2>&1 &
          sleep 3; WAYLAND_DISPLAY=wl-bezel-test Hyprland >$T/hyprland.log 2>&1" </dev/null >/dev/null 2>&1 & )
    sleep 14
    run 'hyprctl eval "hl.monitor({ output = \"\", mode = \"1920x1080\", position = \"0x0\", scale = 1 })" >/dev/null; sleep 1
         echo "configuration errors: [$(hyprctl configerrors | xargs)]  deprecated: [$(hyprctl deprecated-config | xargs)]"
         hyprctl layers -j | grep -q quickshell-bar && echo "ready" || { echo "the shell did not start:"; quickshell log | tail -5; }; warn'
}
run() { [ -f "$T/env.sh" ] || { echo "not running: tools/test-session.sh up"; return 9; }; bash -c ". $T/env.sh; $1"; }
reload() {
    local p; for p in $(theirs); do [ "$(cat "/proc/$p/comm" 2>/dev/null)" = quickshell ] && kill "$p"; done; copy_shell; sleep .7
    run 'hyprctl dispatch "hl.dsp.exec_cmd(\"quickshell\")" >/dev/null; sleep 8; warn'
}

: "${XDG_RUNTIME_DIR:=/run/user/$(id -u)}"; export XDG_RUNTIME_DIR
case ${1:-} in
    up|down|reload) "$1" ;;
    run) run "${2:?commands to run}" ;;
    *) sed -n '2,18p' "$0" | sed 's/^# \{0,1\}//' ;;
esac
