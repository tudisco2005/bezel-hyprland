#!/usr/bin/env bash
# The lock screen crashed and Hyprland shows "the lockscreen app died": log in on another console (Ctrl+Alt+F3) and run
# restart_lockscreen.sh. It unlocks the session (the password was just typed, to log in), starts the shell again, goes
# back to the desktop and logs out of the console. The open programs are not touched.
set -u
say() { printf '%s\n' "$*"; }
die() { say "error: $*" >&2; exit 1; }

: "${XDG_RUNTIME_DIR:=/run/user/$(id -u)}"; export XDG_RUNTIME_DIR

# the Hyprland that is running: a crash or a closed session leaves its folder behind
if [ -z "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]; then
    while read -r d; do
        kill -0 "$(head -1 "$d/hyprland.lock" 2>/dev/null)" 2>/dev/null && HYPRLAND_INSTANCE_SIGNATURE=$(basename "$d") && break
    done < <(ls -td "$XDG_RUNTIME_DIR"/hypr/*/ 2>/dev/null)
fi
[ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ] || die "Hyprland is not running: log in from the first console (Ctrl+Alt+F1)"
export HYPRLAND_INSTANCE_SIGNATURE

ours() {  # ours <program>: its processes inside that Hyprland
    local p
    for p in $(pgrep -xu "$(id -u)" "$1"); do
        tr '\0' '\n' < "/proc/$p/environ" 2>/dev/null | grep -qx "HYPRLAND_INSTANCE_SIGNATURE=$HYPRLAND_INSTANCE_SIGNATURE" && echo "$p"
    done
}
stop() {
    local p; p=$(ours "$1"); [ -n "$p" ] || return 0
    kill $p 2>/dev/null; sleep 1
    p=$(ours "$1"); [ -z "$p" ] || { kill -9 $p 2>/dev/null; sleep .3; }
}
start() { hyprctl dispatch "hl.dsp.exec_cmd(\"$1\")" >/dev/null; }

if [ "$(hyprctl locked)" = true ]; then
    # Hyprland refuses while a lock screen is connected: a frozen one has to go first
    say "Closing the crashed lock screen..."
    stop hyprlock; stop quickshell
    hyprctl eval 'hl.clear_crashed_lockscreen()' >/dev/null; sleep .5
    if [ "$(hyprctl locked)" = true ]; then
        say "Hyprland did not unlock: starting hyprlock, type the password there."
        start hyprlock; sleep 3
        [ -n "$(ours hyprlock)" ] || { start quickshell; die "hyprlock did not start either. Last resort, unsaved work is lost: systemctl reboot"; }
    fi
else say "The screen is not locked."; fi
[ -n "$(ours quickshell)" ] || start quickshell

# back to the desktop, only from a text console (not over ssh)
[[ $(tty) =~ ^/dev/tty[0-9]+$ ]] || { say "Done."; exit 0; }
for s in $(loginctl list-sessions --no-legend | awk -v u="$(id -un)" '$3 == u {print $1}'); do
    [ "$(loginctl show-session "$s" -p Type --value)" = wayland ] || continue
    vt=$(loginctl show-session "$s" -p VTNr --value)
    [ "${vt:-0}" -gt 0 ] || continue
    loginctl activate "$s" 2>/dev/null || chvt "$vt" 2>/dev/null || break
    kill -HUP "$PPID"      # leave no open login behind a locked screen
    exit 0
done
say "Done: go back to the desktop with Ctrl+Alt+F1. Then come back here and type exit, to leave no open login."
