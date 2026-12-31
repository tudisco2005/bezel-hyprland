pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

// How full the disks are, USB sticks and external ones too
Singleton {
    id: root

    readonly property int limit: Config.runtime.bar.alerts.disk     // percent, from here on the bar warns
    property var disks: []                      // [{ mount, name, stick, size, free, percent }], bytes, fullest first
    readonly property var full: disks.filter(d => limit < 100 && d.percent >= limit)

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
                            || /^\/(boot|efi|run(?!\/media\/)|snap|var\/lib\/(docker|containers|flatpak))(\/|$)/.test(m[6]))
                        continue;
                    // The subvolumes of a btrfs disk are all the same space: the shortest path stands for it
                    if (found[m[1]] && found[m[1]].mount.length <= m[6].length)
                        continue;
                    const [size, used, free] = [Number(m[3]), Number(m[4]), Number(m[5])];
                    // like df: what only root may use does not count as free
                    if (used + free === 0)
                        continue;
                    const stick = /^(\/run)?\/media\//.test(m[6]);     // where file managers put what is plugged in
                    const name = m[6] === "/" ? "System" : stick ? m[6].split("/").pop() : m[6];
                    found[m[1]] = { mount: m[6], name, stick, size, free, percent: 100 * used / (used + free) };
                }
                const next = Object.values(found).sort((a, b) => b.percent - a.percent);
                if (JSON.stringify(next) !== JSON.stringify(root.disks))
                    root.disks = next;
            }
        }
    }
    Timer {
        // more often once it is getting tight, so that the icon goes away soon after cleaning up
        interval: root.full.length > 0 ? 10000 : 30000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.refresh()
    }
}
