pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Small state that survives restarts: the stopwatch, the timer (see Countdown.qml), equalizer bands, the place for
// the weather and do not disturb
Singleton {
    id: root

    readonly property bool stopwatchRunning: saved.stopwatchStart > 0
    readonly property bool stopwatchActive: stopwatchRunning || saved.stopwatchElapsed > 0

    property alias equalizer: saved.equalizer
    property alias weatherPlace: saved.weatherPlace
    property alias dnd: saved.dnd
    property alias timerTotal: saved.timerTotal
    property alias timerEnd: saved.timerEnd
    property alias timerLeft: saved.timerLeft
    property alias timerInBar: saved.timerInBar

    // Elapsed milliseconds at the given time
    function stopwatchElapsed(now: real): real {
        return saved.stopwatchElapsed + (stopwatchRunning ? Math.max(0, now - saved.stopwatchStart) : 0);
    }

    function toggleStopwatch(): void {
        const now = Date.now();
        if (stopwatchRunning) {
            saved.stopwatchElapsed = stopwatchElapsed(now);
            saved.stopwatchStart = 0;
        } else {
            saved.stopwatchStart = now;
        }
    }

    function resetStopwatch(): void {
        saved.stopwatchStart = 0;
        saved.stopwatchElapsed = 0;
    }

    FileView {
        path: Quickshell.statePath("state.json")
        blockLoading: true
        printErrors: false // the file does not exist on the first run
        onAdapterUpdated: writeAdapter()

        JsonAdapter {
            id: saved
            property real stopwatchStart: 0
            property real stopwatchElapsed: 0
            property real timerTotal: 0       // milliseconds it was set to
            property real timerEnd: 0         // when it rings, 0 = not running
            property real timerLeft: 0        // what is left while it does not run
            property bool timerInBar: true
            property list<real> equalizer: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0] // dB per band
            property var weatherPlace: ({})   // { name, latitude, longitude }, empty = time zone
            property bool dnd: false          // notifications do not pop up
        }
    }
}
