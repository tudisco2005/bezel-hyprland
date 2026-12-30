#!/usr/bin/env bash
# Ends the session cleanly: session.sh logout | reboot | poweroff
# Asks every window to close and waits for it, so apps can save. If something is still open after a while
# (usually an "unsaved changes" question) nothing happens: answer it, or run the same action again to force it.
# (hyprshutdown did this before, but it can crash after closing the shell and leave an empty screen.)
action=${1:-logout}
mark=${XDG_RUNTIME_DIR:-/tmp}/session-forced

finish() {
    rm -f "$mark"
    case $action in
        reboot)   systemctl reboot ;;
        poweroff) systemctl poweroff ;;
        *)        hyprctl dispatch 'hl.dsp.exit()' ;;
    esac
}

# second time within 30 s: don't wait any more
if [ -e "$mark" ] && [ $(( $(date +%s) - $(stat -c %Y "$mark") )) -lt 30 ]; then finish; exit; fi

addresses() { hyprctl clients -j | jq -r '.[] | select(.mapped) | .address'; }
for a in $(addresses); do
    hyprctl dispatch "hl.dsp.window.close({ window = \"address:$a\" })" >/dev/null
done
for _ in $(seq 60); do
    [ -z "$(addresses)" ] && { finish; exit; }
    sleep 0.1
done

touch "$mark"
notify-send -a Session -i system-log-out "Some windows are still open" "Close them, or repeat within 30 seconds to force it."
