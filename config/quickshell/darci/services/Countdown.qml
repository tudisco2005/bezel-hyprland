pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// The timer of the time panel. It is kept as the moment it rings (Store.timerEnd), so it goes on through a restart of
// the shell and through suspend; one that ran out meanwhile is announced as soon as the shell is back.
Singleton {
    id: root

    readonly property bool running: Store.timerEnd > 0
    readonly property bool active: running || Store.timerLeft > 0
    property real clock: Date.now()
    readonly property real left: running ? Math.max(0, Store.timerEnd - clock) : Store.timerLeft
    readonly property int seconds: Math.ceil(left / 1000)

    // More (or less) time, also while it runs
    function add(minutes: real): void {
        clock = Date.now();
        const next = Math.max(0, Math.min(86400000, left + minutes * 60000));
        Store.timerTotal = Math.max(0, Math.min(86400000, active ? Store.timerTotal + minutes * 60000 : next));
        if (next === 0)
            reset();
        else if (running)
            Store.timerEnd = clock + next;
        else
            Store.timerLeft = next;
    }
    function toggle(): void {
        clock = Date.now();
        if (running) {
            Store.timerLeft = left;
            Store.timerEnd = 0;
        } else if (Store.timerLeft > 0) {
            Store.timerEnd = clock + Store.timerLeft;
            Store.timerLeft = 0;
        }
    }
    function reset(): void {
        Store.timerEnd = 0;
        Store.timerLeft = 0;
        Store.timerTotal = 0;
    }

    function ring(): void {
        const late = Date.now() - Store.timerEnd > 60000;
        const text = late ? `It ended at ${Qt.formatDateTime(new Date(Store.timerEnd), "HH:mm")}` : `After ${Format.clock(Store.timerTotal / 1000)}`;
        reset();
        Quickshell.execDetached(["sh", "-c", `
            notify-send -u critical -a Timer -i alarm-symbolic "Time is up" "$1"
            f=/usr/share/sounds/freedesktop/stereo/alarm-clock-elapsed.oga
            [ -f "$f" ] && command -v pw-play >/dev/null && { pw-play "$f"; pw-play "$f"; }`, "timer", text]);
    }

    // quickshell ipc call timer start 5
    IpcHandler {
        target: "timer"
        function start(minutes: string): void {
            const total = Math.max(0, Math.min(1440, Number(minutes) || 0)) * 60000;
            root.clock = Date.now();
            Store.timerTotal = total;
            Store.timerLeft = 0;
            Store.timerEnd = total > 0 ? root.clock + total : 0;
        }
        function toggle(): void { root.toggle(); }
        function stop(): void { root.reset(); }
    }

    Timer {
        // the first look a little later: the shell shows its own notifications, and has to be ready for that
        property bool ready: false
        interval: ready ? 1000 - Date.now() % 1000 + 5 : 3000
        running: root.running
        repeat: true
        onTriggered: {
            ready = true;
            root.clock = Date.now();
            if (root.clock >= Store.timerEnd)
                root.ring();
        }
    }
}
