pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Temperatures and fans of the whole machine, and the speed of the fans where a service can set it (system/bezel-fans)
Singleton {
    id: root

    property bool wanted: false         // the panel is open: read more often
    property var sensors: []            // [{ part, device, name, temp, limit }]
    property var fans: []               // [{ name, rpm }]
    property bool control: false        // this machine has fans that can be set

    // How near a sensor is to its own limit counts, not the degrees: 60 is nothing for a processor and a lot for a battery
    readonly property var hottest: sensors.reduce((a, b) => !a || heat(b) > heat(a) ? b : a, null)
    readonly property real level: hottest ? heat(hottest) : 0

    function heat(sensor: var): real {
        return sensor.temp / sensor.limit;
    }

    // The hottest sensor of a part ("cpu", "gpu", "memory", "drive", ...)
    function part(name: string): var {
        return sensors.filter(s => s.part === name).reduce((a, b) => !a || heat(b) > heat(a) ? b : a, null);
    }

    onWantedChanged: reader.running = false     // starts again with the other rhythm

    Process {
        id: reader
        running: true
        // The NVIDIA card only every half minute while nobody looks, or it could never go to sleep
        command: ["python3", Quickshell.shellPath("darci/scripts/sensors.py"), root.wanted ? "2" : "4", root.wanted ? "2" : "30"]
        stdout: SplitParser {
            onRead: line => {
                try {
                    Object.assign(root, JSON.parse(line));
                } catch (e) {
                    console.warn("sensors:", e);
                }
            }
        }
    }
    Timer { interval: 200; running: !reader.running; repeat: true; onTriggered: reader.running = true }

    // ---- Speed of the fans

    property bool answered: false       // the service is there
    property string mode: "auto"        // "auto", "manual" or "max"
    property int cpuSpeed: 50           // percent, in manual mode
    property int gpuSpeed: 50
    property bool guard: false          // full speed because of the heat, whatever was chosen
    property bool failed: false         // the laptop refused
    readonly property int lowest: 30

    function setMode(value: string): void {
        mode = value;
        send();
    }
    function setSpeed(fan: string, percent: real): void {
        const value = Math.round(Math.max(lowest, Math.min(100, percent)));
        if (fan === "cpu")
            cpuSpeed = value;
        else
            gpuSpeed = value;
        settle.restart();               // the laptop is slow to answer: not at every pixel of the slider
    }
    function send(): void {
        service.write(JSON.stringify({ mode, cpu: cpuSpeed, gpu: gpuSpeed }) + "\n");
        service.flush();
    }
    Timer { id: settle; interval: 150; onTriggered: root.send() }

    Socket {
        id: service
        path: "/run/bezel-fans.sock"
        connected: root.wanted && root.control
        onConnectedChanged: {
            root.answered = false;
            if (connected) {
                write("{}\n");
                flush();
            }
        }
        parser: SplitParser {
            onRead: line => {
                const state = JSON.parse(line);
                root.answered = state.available;
                root.guard = state.guard;
                root.failed = !state.ok;
                if (settle.running)     // a newer choice is on its way
                    return;
                root.mode = state.mode;
                root.cpuSpeed = state.cpu;
                root.gpuSpeed = state.gpu;
            }
        }
    }
}
