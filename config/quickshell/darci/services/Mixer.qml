pragma Singleton

import QtQuick
import QtQml
import Quickshell
import Quickshell.Services.Pipewire

// The apps that are making a sound right now, each with its own volume. Only looks while the panel is open.
Singleton {
    id: root

    property bool wanted: false
    property var playing: []        // PwNode of each sound: an app with two of them is there twice

    // The equalizer passes the sound of all the others on, and is not one of them
    readonly property var streams: Pipewire.nodes.values.filter(n => n.type === PwNodeType.AudioOutStream && n.audio && !n.name.startsWith("qs-equalizer"))
    property var heard: ({})        // node id -> when it was last heard
    property var levels: ({})       // node id -> loudest moment since the last look, 0 to 1

    function refresh(): void {
        const now = Date.now();
        const links = Pipewire.linkGroups.values;
        const last = {};
        for (const node of streams) {
            // An app in pause keeps its place in PipeWire. Some stop sending, others go on and send silence
            const flowing = links.some(l => l.source === node && l.state === PwLinkState.Active);
            const quiet = node.audio.muted || node.audio.volume < 0.005;     // by choice: it has to stay, to be turned up again
            if (flowing && (quiet || levels[node.id] > 0.0002))
                last[node.id] = now;
            else if (now - (heard[node.id] ?? 0) < 5000)
                last[node.id] = heard[node.id];     // between two songs it does not disappear
        }
        heard = last;
        levels = {};
        const next = streams.filter(n => last[n.id]).sort((a, b) => a.id - b.id);
        if (next.length !== playing.length || next.some((n, i) => n !== playing[i]))
            playing = next;
    }

    // What the app calls itself, from the most to the least useful to find its icon
    function names(node: PwNode): var {
        const p = node?.properties ?? {};
        return [p["application.id"], p["application.process.binary"], p["application.icon-name"], p["application.name"], node?.description, node?.name].filter(n => n);
    }
    function name(node: PwNode): string {
        const known = names(node).find(n => Apps.entry(n));
        return known ? Apps.name(known) : node?.properties["application.name"] || node?.description || node?.name || "";
    }
    function icon(node: PwNode): string {
        return names(node).map(n => Apps.icon(n)).find(i => i) ?? "";
    }
    // The song or the video, if it says more than the name
    function title(node: PwNode): string {
        const title = node?.properties["media.name"] ?? "";
        return [name(node), node?.name, "Playback", "AudioStream", "playback", "audio-src"].includes(title) ? "" : title;
    }

    Instantiator {
        model: ScriptModel { values: root.wanted ? root.streams : [] }
        delegate: PwNodePeakMonitor {
            required property var modelData
            node: modelData
            enabled: root.wanted
            onPeakChanged: root.levels[modelData.id] = Math.max(peak, root.levels[modelData.id] ?? 0)
        }
    }

    // Volume, name and links are only known for tracked objects
    PwObjectTracker { objects: root.wanted ? [...root.streams, ...Pipewire.linkGroups.values] : [] }

    Timer {
        interval: 400
        running: root.wanted
        repeat: true
        triggeredOnStart: true
        onTriggered: root.refresh()
    }
    onWantedChanged: if (!wanted) playing = []
}
