pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// How full the disks are. Fixed ones only: a stick or a camera that is full is nobody's problem.
Singleton {
    id: root

    readonly property int limit: 90             // percent, from here on the bar warns
    property var disks: []                      // [{ mount, size, free, percent }], bytes, fullest first
    readonly property var full: disks.filter(d => d.percent >= limit)
    readonly property var fullest: disks[0] ?? null

    // Yellow at the limit, red when there is nothing left
    function urgency(percent: real): real {
        return Math.max(0, Math.min(1, (percent - limit) / (99 - limit)));
    }

    function refresh(): void {
        df.running = true;
    }

    Process {
        id: df
        command: ["timeout", "10", "df", "-lB1", "--output=source,fstype,size,used,avail,target"]
        stdout: StdioCollector {
            onStreamFinished: {
                const found = {};
                for (const line of text.trim().split("\n").slice(1)) {
                    const m = line.match(/^(\S+)\s+(\S+)\s+(\d+)\s+(\d+)\s+(\d+)\s+(\/.*)$/);
                    if (!m || !m[1].startsWith("/dev/") || /^(squashfs|erofs|iso9660|udf)$/.test(m[2])
                            || /^\/(boot|efi|run|snap|var\/lib\/(docker|containers|flatpak))(\/|$)/.test(m[6]))
                        continue;
                    // The subvolumes of a btrfs disk are all the same space: the shortest path stands for it
                    if (found[m[1]] && found[m[1]].mount.length <= m[6].length)
                        continue;
                    const [size, used, free] = [Number(m[3]), Number(m[4]), Number(m[5])];
                    // like df: what only root may use does not count as free
                    if (used + free > 0)
                        found[m[1]] = { mount: m[6], size, free, percent: 100 * used / (used + free) };
                }
                const next = Object.values(found).sort((a, b) => b.percent - a.percent);
                if (JSON.stringify(next) !== JSON.stringify(root.disks))
                    root.disks = next;
            }
        }
    }
    Timer {
        // more often once it is getting tight, so that the icon goes away soon after cleaning up
        interval: root.full.length > 0 ? 10000 : 60000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.refresh()
    }
}
