pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import qs.config

/*
    Who is using microphone, camera, location or screen sharing right now.
    The answer comes from privacy-dots (scripts/privacy/privacy_dots.sh, unchanged). It starts some twenty programs
    each time, so it is only asked when something may have changed: a recording or a screen share that starts or
    ends in PipeWire, a camera that is opened, the location service that starts.
*/
Singleton {
    id: root

    // { mic, cam, loc, scr } -> true while in use
    property var on: ({})
    property string details: ""     // "Mic: … | Cam: … | Location: … | Screen sharing: …"
    readonly property bool any: active.length > 0
    readonly property bool wanted: Config.initialized && Config.runtime.bar.modules.statusIcons.privacyDotsEnabled

    // colours of privacy-dots
    readonly property var kinds: [
        { key: "mic", color: "#30D158" },
        { key: "cam", color: "#FF9F0A" },
        { key: "loc", color: "#0A84FF" },
        { key: "scr", color: "#9B32FA" }
    ]
    readonly property var active: kinds.filter(k => on[k.key])

    // ---- Signs that something changed

    // Everything in PipeWire but the apps that only play sound, and what they record from
    readonly property string streams: {
        const listeners = Pipewire.nodes.values.filter(n => n.type !== PwNodeType.AudioOutStream);
        const ids = new Set(listeners.filter(n => n.type === PwNodeType.AudioInStream).map(n => n.id));
        const links = Pipewire.linkGroups.values.filter(l => ids.has(l.target?.id)).map(l => `${l.source?.id}>${l.target.id}`);
        return [...listeners.map(n => n.id), ...links].sort().join(" ");
    }
    property string devices: ""

    function look(): void {
        // How many times the driver of each camera is open: the kernel counts it as uses of the module
        modules.reload();
        const lines = modules.text().split("\n").map(line => line.split(" "));
        const drivers = (lines.find(l => l[0] === "videodev")?.[3] ?? "").split(",").filter(name => name && name !== "-");
        const cameras = lines.filter(l => drivers.includes(l[0])).map(l => `${l[0]}:${l[2]}`).join(" ");
        location.reload();
        devices = `${cameras}|${location.text().trim()}`;
    }

    FileView { id: modules; path: "/proc/modules"; blockAllReads: true; printErrors: false }
    FileView { id: location; path: "/sys/fs/cgroup/system.slice/geoclue.service/cgroup.procs"; blockAllReads: true; printErrors: false }
    Timer { interval: 2000; running: root.wanted; repeat: true; triggeredOnStart: true; onTriggered: root.look() }

    onStreamsChanged: changed()
    onDevicesChanged: changed()
    onWantedChanged: wanted ? changed() : (on = ({}))

    function changed(): void {
        if (!wanted)
            return;
        soon.restart();
        again.restart();
    }
    Timer { id: soon; interval: 250; onTriggered: root.query() }
    Timer { id: again; interval: 2500; onTriggered: root.query() }     // a recording takes a moment to get going
    // While something is on, to notice a pause; otherwise only to be on the safe side
    Timer { interval: root.any ? 10000 : 120000; running: root.wanted; repeat: true; onTriggered: root.query() }

    function query(): void {
        if (ask.running)
            soon.restart();
        else
            ask.running = true;
    }

    Process {
        id: ask
        command: [Quickshell.shellPath("scripts/privacy/privacy_dots.sh")]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const answer = JSON.parse(text);
                    const now = {};
                    for (const kind of root.kinds)
                        now[kind.key] = root.wanted && answer.class.split(" ").includes(`${kind.key}-on`);
                    // only real changes, so the bar isn't rebuilt every time
                    if (JSON.stringify(now) !== JSON.stringify(root.on))
                        root.on = now;
                    root.details = answer.tooltip;
                } catch (e) {
                    root.on = ({});
                }
            }
        }
    }
}
