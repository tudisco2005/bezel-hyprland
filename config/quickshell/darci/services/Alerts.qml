pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

// What is nearly full or working at its limit: disks, memory, processor, graphics card.
// The bar shows it only while it lasts. The limits are in the settings, Bar > Alerts; 100 turns one off.
Singleton {
    id: root

    readonly property var limits: Config.runtime.bar.alerts

    // Averages: a program that starts takes the whole processor for a moment, and that is fine
    function recent(history: var, count: int): real {
        const last = history.slice(-count);
        return last.length < count ? 0 : last.reduce((a, b) => a + b, 0) / count;
    }
    readonly property real cpu: recent(SysInfo.cpuHistory, 3)           // 6 seconds
    readonly property real memory: recent(SysInfo.memoryHistory, 2)
    property real gpu: 0                                                 // the busiest one

    // [{ id, icon, value, limit, panel }]
    readonly property var all: [
        ...Disks.full.map(d => ({ id: d.mount, icon: d.stick ? "󰕓" : "󰋊", value: d.percent, limit: Disks.limit, panel: "disk" })),
        ...[{ id: "cpu", icon: "󰻠", value: cpu, limit: limits.cpu, panel: "battery" },
            { id: "gpu", icon: "󰢮", value: gpu, limit: limits.gpu, panel: "battery" },
            { id: "memory", icon: "󰍛", value: memory, limit: limits.memory, panel: "battery" }]
            .filter(a => a.limit < 100 && a.value >= a.limit)
    ]
    readonly property var ids: all.map(a => a.id)

    function find(id: string): var {
        return all.find(a => a.id === id) ?? null;
    }

    // Ends by itself on machines whose graphics card does not tell
    Process {
        running: Config.initialized && root.limits.gpu < 100
        command: ["python3", Quickshell.shellPath("darci/scripts/power-stats.py"), "10", "gpu"]
        stdout: SplitParser {
            onRead: line => {
                try {
                    root.gpu = Math.max(0, ...JSON.parse(line).gpus.map(g => g.busy ?? 0));
                } catch (e) {
                    console.warn("gpu:", e);
                }
            }
        }
        onExited: root.gpu = 0
    }
}
