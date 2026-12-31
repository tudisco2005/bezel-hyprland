pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

// Languages of the keyboard: the ones in kb_layout of hyprland.lua, and which one is active.
// SUPER+K (hypr/bezel/binds.lua) or the bar change it, for all keyboards at once.
Singleton {
    id: root

    property var codes: []      // ["it", "us"]
    property int active: 0
    readonly property bool several: codes.length > 1
    readonly property string code: codes[active] ?? ""

    readonly property var names: ({
        it: "Italian", us: "English (US)", gb: "English (UK)", de: "German", fr: "French", es: "Spanish", pt: "Portuguese",
        ch: "Swiss", at: "Austrian", be: "Belgian", nl: "Dutch", pl: "Polish", ru: "Russian", ua: "Ukrainian", gr: "Greek", tr: "Turkish"
    })
    function name(code: string): string {
        return names[code] ?? code.toUpperCase();
    }

    function choose(index: int): void {
        active = index;     // at once, the answer of Hyprland follows
        Quickshell.execDetached(["hyprctl", "switchxkblayout", "all", `${index}`]);
    }
    function next(): void {
        if (several)
            choose((active + 1) % codes.length);
    }

    Connections {
        target: Hyprland
        function onRawEvent(event: var): void {
            if (event.name === "activelayout" || event.name === "configreloaded")
                query.running = true;
        }
    }

    Process {
        id: query
        running: true
        command: ["hyprctl", "devices", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const boards = JSON.parse(text).keyboards;
                    const main = boards.find(k => k.main) ?? boards[0];
                    const codes = (main?.layout ?? "").split(",").map(c => c.trim()).filter(c => c);
                    if (JSON.stringify(codes) !== JSON.stringify(root.codes))
                        root.codes = codes;
                    root.active = main?.active_layout_index ?? 0;
                } catch (e) {
                    console.warn("keyboard layouts:", e);
                }
            }
        }
    }
}
