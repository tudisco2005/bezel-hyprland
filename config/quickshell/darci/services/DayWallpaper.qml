pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Wallpaper of the day: a folder with a picture for each part of the day. Which one belongs to which hour, and how
// the pictures are named, is in hypr/scripts/wallpaper.sh; this calls it when the next one is due.
Singleton {
    id: root

    readonly property string state: Quickshell.env("HOME") + "/.local/state/"
    property string folder: ""
    readonly property bool active: folder !== ""

    // Real sunrise and sunset, from the weather. Without them the script takes seven and seven
    readonly property var today: Weather.days[0] ?? null
    readonly property string sun: today?.sunrise && today?.sunset ? `${today.sunrise} ${today.sunset}` : ""
    onSunChanged: {
        if (sun && sun !== sunFile.text().trim()) {
            sunFile.setText(sun + "\n");
            soon.restart();
        }
    }
    onFolderChanged: soon.restart()

    FileView { id: sunFile; path: root.state + "wallpaper-sun"; blockLoading: true; printErrors: false }
    FileView {
        path: root.state + "wallpaper-day"
        watchChanges: true
        printErrors: false      // missing until the first one
        onFileChanged: reload()
        onLoaded: root.folder = text().trim()
        onLoadFailed: root.folder = ""
    }

    Timer { id: soon; interval: 3000; onTriggered: if (root.active) change.running = true }
    // At the next change, and every ten minutes at the latest: after a suspend the timer would be late
    Timer { id: due; onTriggered: if (root.active) change.running = true }

    Process {
        id: change
        command: [Quickshell.env("HOME") + "/.config/hypr/scripts/wallpaper.sh", "day"]
        stdout: StdioCollector {
            onStreamFinished: {
                due.interval = Math.max(5, Math.min(600, parseInt(text) || 600)) * 1000;
                if (root.active)
                    due.restart();
            }
        }
    }
}
