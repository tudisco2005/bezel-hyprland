pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Network traffic. The rates of the whole machine are always recorded, for the charts. Which program makes them
// comes from a small system service (system/bezel-nettraffic), that only runs while the panel is open.
Singleton {
    id: root

    readonly property int samples: 150          // five minutes
    readonly property int sampleSeconds: 2

    property real down: 0                       // bytes per second
    property real up: 0
    property list<real> downHistory: []
    property list<real> upHistory: []
    property real totalDown: 0                  // bytes since the machine was started
    property real totalUp: 0

    property bool wanted: false                 // the panel is open
    property bool available: true               // the service answers
    property var apps: []                       // [{ name, down, up, connections }], busiest first

    // ---- The whole machine

    // Real network cards only: what goes through a VPN, a bridge or a container passes there a second time
    readonly property var virtualCard: /^(lo|veth|docker|br-|virbr|vnet|tun|tap|wg|tailscale|podman|lxc|lxd|incus|dummy|ifb|bond|team)/
    property real lastAt: 0

    function measure(): void {
        counters.reload();
        let received = 0, sent = 0;
        for (const line of counters.text().split("\n").slice(2)) {
            const [name, values] = line.split(":");
            if (!values || virtualCard.test(name.trim()))
                continue;
            const f = values.trim().split(/\s+/);
            received += Number(f[0]);
            sent += Number(f[8]);
        }
        const now = Date.now();
        const seconds = (now - lastAt) / 1000;
        // Not the first reading, nor the one after a sleep. A card that goes away takes its count with it.
        if (lastAt > 0 && seconds < 5 * sampleSeconds) {
            down = Math.max(0, received - totalDown) / seconds;
            up = Math.max(0, sent - totalUp) / seconds;
            downHistory = [...downHistory, down].slice(-samples);
            upHistory = [...upHistory, up].slice(-samples);
        }
        lastAt = now;
        totalDown = received;
        totalUp = sent;
    }

    FileView { id: counters; path: "/proc/net/dev"; blockAllReads: true }
    Timer {
        interval: root.sampleSeconds * 1000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.measure()
    }

    // ---- Program by program

    property var reading: ({})      // the block of lines that is coming in: name -> { down, up, connections }
    property var owners: ({})       // connection -> program: one that was just closed no longer says whose it was
    property var known: ({})        // name -> { ..., weight, last }

    function read(line: string): void {
        if (line.startsWith("Refreshing")) {     // a new reading starts: the one before is complete
            publish();
            return;
        }
        const m = line.match(/^connection: <\d+> <(.+?)>:(\d+) => (\S+) \((\w+)\) up\/down Bps: (\d+)\/(\d+) process: "(.*)"$/);
        if (!m || m[1] === "lo")    // programs of this machine talking to each other
            return;
        const key = [m[1], m[2], m[3], m[4]].join(" ");
        if (m[7] !== "<UNKNOWN>")
            owners[key] = m[7];
        const name = owners[key] ?? "";
        const app = reading[name] ?? { down: 0, up: 0, connections: 0 };
        reading[name] = app;
        app.up += Number(m[5]);
        app.down += Number(m[6]);
        app.connections++;
    }

    function publish(): void {
        const next = {};
        const at = Date.now();
        for (const name of new Set([...Object.keys(known), ...Object.keys(reading)])) {
            const now = reading[name] ?? { down: 0, up: 0, connections: 0 };
            const before = known[name] ?? { weight: now.down + now.up, last: at };
            const last = now.down + now.up > 0 ? at : before.last;
            // Quiet ones stay for a few seconds, and the order follows an average: otherwise the list would jump about
            if (at - last < 8000)
                next[name] = Object.assign({ name, last, weight: before.weight * 0.7 + (now.down + now.up) * 0.3 }, now);
        }
        known = next;
        reading = {};
        apps = Object.values(next).sort((a, b) => b.weight - a.weight);
    }

    onWantedChanged: {
        available = true;
        reading = {};
        owners = {};
        known = {};
        apps = [];
    }

    Socket {
        path: "/run/bezel-nettraffic.sock"
        connected: root.wanted
        // Readings end with an empty line, and SplitParser hands that over glued to the line after it
        parser: SplitParser { onRead: lines => lines.split("\n").forEach(root.read) }
        onError: root.available = false
    }
}
