pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Charge of the battery over the last day, one reading every two minutes and one at every plug or unplug.
// Kept in a file, so that the chart goes on after a restart.
Singleton {
    id: root

    readonly property int keep: 24 * 3600
    readonly property int every: 120
    // More than this between two readings: the machine was off or asleep
    readonly property int gap: 3 * every

    property var samples: []    // [{ at: seconds since 1970, percent, plugged }], oldest first
    property bool loaded: false

    function record(): void {
        if (!loaded || !Battery.present || Battery.percent <= 0)
            return;
        const at = Math.round(Date.now() / 1000);
        samples = [...samples.filter(s => s.at > at - keep && s.at < at), { at, percent: Battery.percent, plugged: Battery.plugged }];
        file.setText(JSON.stringify(samples));
    }

    readonly property bool plugged: Battery.plugged
    readonly property bool present: Battery.present
    onPluggedChanged: settle.restart()
    onPresentChanged: settle.restart()
    // state and charge do not arrive together
    Timer { id: settle; interval: 1500; onTriggered: root.record() }

    Timer {
        interval: root.every * 1000
        running: Battery.present
        repeat: true
        onTriggered: root.record()
    }

    FileView {
        id: file
        path: Quickshell.statePath("battery-history.json")
        blockLoading: true
        printErrors: false // the file does not exist on the first run
    }

    Component.onCompleted: {
        try {
            const read = JSON.parse(file.text() || "[]");
            samples = Array.isArray(read) ? read : [];
        } catch (e) {
            console.warn("Battery history could not be read, starting over:", e);
        }
        loaded = true;
        settle.restart();
    }
}
