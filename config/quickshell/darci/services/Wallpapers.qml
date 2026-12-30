pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// The wallpaper in use: whatever ~/.local/state/wallpaper points to (scripts/wallpaper.sh sets it)
Singleton {
    id: root

    property string current: ""
    readonly property string name: current.split("/").pop().replace(/\.[^.]+$/, "")

    function refresh(): void {
        read.running = true;
    }

    Process {
        id: read
        running: true
        command: ["readlink", "-f", Quickshell.env("HOME") + "/.local/state/wallpaper"]
        stdout: StdioCollector { onStreamFinished: root.current = text.trim() }
    }
}
