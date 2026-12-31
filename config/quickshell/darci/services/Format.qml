pragma Singleton

import Quickshell

Singleton {
    // 5400 -> "1 h 30 min"
    function duration(seconds: real): string {
        const minutes = Math.round(seconds / 60);
        return minutes >= 60 ? `${Math.floor(minutes / 60)} h ${minutes % 60} min` : `${minutes} min`;
    }

    // Bytes per second: 1536000 -> "1.5 MB/s"
    function rate(bytes: real): string {
        return bytes >= 1e6 ? `${(bytes / 1e6).toFixed(1)} MB/s` : `${Math.round(bytes / 1e3)} kB/s`;
    }

    // Bytes: 1536000000 -> "1.5 GB"
    function size(bytes: real): string {
        return bytes >= 999.5e9 ? `${(bytes / 1e12).toFixed(1)} TB`
            : bytes >= 1e9 ? `${(bytes / 1e9).toFixed(1)} GB` : `${Math.round(bytes / 1e6)} MB`;
    }

    // 62 -> "01:02", 3700 -> "1:01:40"
    function clock(seconds: real): string {
        const s = Math.max(0, Math.floor(seconds));
        const pad = n => String(n).padStart(2, "0");
        return s >= 3600 ? `${Math.floor(s / 3600)}:${pad(Math.floor(s / 60) % 60)}:${pad(s % 60)}`
                         : `${pad(Math.floor(s / 60))}:${pad(s % 60)}`;
    }

    // Local date as "2026-12-15"
    function day(date: date): string {
        return Qt.formatDate(date, "yyyy-MM-dd");
    }
}
