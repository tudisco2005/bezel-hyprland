pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

/*
    Who is using microphone, camera, location or screen sharing right now.
    The answer comes from privacy-dots (scripts/privacy/privacy_dots.sh, unchanged), asked every 3 seconds.
*/
Singleton {
    id: root

    // { mic, cam, loc, scr } -> true while in use
    property var on: ({})
    property string details: ""     // "Mic: … | Cam: … | Location: … | Screen sharing: …"
    readonly property bool any: active.length > 0

    // colours of privacy-dots
    readonly property var kinds: [
        { key: "mic", color: "#30D158" },
        { key: "cam", color: "#FF9F0A" },
        { key: "loc", color: "#0A84FF" },
        { key: "scr", color: "#9B32FA" }
    ]
    readonly property var active: kinds.filter(k => on[k.key])

    Timer {
        interval: 3000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: if (!ask.running) ask.running = true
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
                        now[kind.key] = answer.class.split(" ").includes(`${kind.key}-on`);
                    // only real changes, so the bar isn't rebuilt every 3 seconds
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
