pragma Singleton
// Clipboard history (cliphist). Read when the launcher's Clipboard tab opens.
import QtQuick
import Quickshell
import Quickshell.Io
import qs.bezel.config

Singleton {
    id: root
    // [{ line, text, image, info }] (line = full cliphist line, needed to copy/delete; image = name of its small version)
    property var items: []
    property var ready: ({})        // small versions that exist, by name: see scripts/clip-thumbs.sh
    readonly property string thumbs: Quickshell.env("XDG_RUNTIME_DIR") + "/bezel-clip"

    function refresh() {
        list.running = true;
        if (Config.launcher.clipboardImages) {
            small.running = true;
        } else if (Object.keys(ready).length > 0) {     // switched off: the small versions go away
            ready = {};
            Quickshell.execDetached(["rm", "-rf", thumbs]);
        }
    }
    function thumb(name) { return name && ready[name] ? `file://${thumbs}/${name}.png` : ""; }
    function copy(line) { Quickshell.execDetached(["sh", "-c", 'printf "%s" "$1" | cliphist decode | wl-copy', "sh", line]); }
    function remove(line) {
        Quickshell.execDetached(["sh", "-c", 'printf "%s" "$1" | cliphist delete', "sh", line]);
        const gone = items.find(i => i.line === line);
        if (gone?.image) Quickshell.execDetached(["rm", "-f", `${thumbs}/${gone.image}.png`]);
        items = items.filter(i => i.line !== line);
    }
    // the whole history; what can be pasted right now stays
    function clear() {
        Quickshell.execDetached(["sh", "-c", 'cliphist wipe; rm -rf "$1"', "sh", thumbs]);
        items = [];
        ready = {};
    }

    Process {
        id: list
        command: ["cliphist", "list"]
        stdout: StdioCollector {
            onStreamFinished: root.items = text.split("\n").filter(l => l).slice(0, 200).map(l => {
                const t = l.split("\t").slice(1).join("\t");
                if (!t.startsWith("[[ binary")) return { line: l, text: t, image: "", info: "" };
                // "[[ binary data 2 MiB png 1920x947 ]]"
                const [, size, type, pixels] = t.match(/^\[\[ binary data (.+?) (\w+) (\d+x\d+) \]\]/) ?? [];
                return { line: l, text: pixels ? `Image ${pixels.replace("x", " × ")}` : "Image", image: pixels ? String(Qt.md5(l)) : "", info: pixels ? `${type.toUpperCase()}, ${size}` : "" };
            })
        }
    }
    Process {
        id: small
        command: [Quickshell.shellPath("bezel/scripts/clip-thumbs.sh"), root.thumbs]
        stdout: SplitParser {
            onRead: name => {
                if (root.ready[name]) return;
                root.ready = Object.assign({}, root.ready, { [name]: true });
            }
        }
    }
}
