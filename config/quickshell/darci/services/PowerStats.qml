pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// What the machine is using right now, beyond the processor and memory of SysInfo: GPUs, watts, disk and network.
// Only measures while something is showing it. null means that this machine does not tell.
Singleton {
    id: root

    property bool wanted: false
    property var gpus: []            // [{ name, asleep, busy, temperature, watts }]
    property var cpuWatts: null
    property var batteryWatts: null
    property var disk: [0, 0]        // read, written, bytes per second
    property var net: [0, 0]         // down, up

    Process {
        running: root.wanted
        command: ["python3", Quickshell.shellPath("darci/scripts/power-stats.py"), `${SysInfo.sampleSeconds}`]
        stdout: SplitParser {
            onRead: line => {
                try {
                    Object.assign(root, JSON.parse(line));
                } catch (e) {
                    console.warn("power-stats:", e);
                }
            }
        }
    }
}
