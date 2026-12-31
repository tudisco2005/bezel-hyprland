pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.UPower
import qs.bezel.services as Bezel
import qs.config

// Animated wallpaper: which video (chosen by hypr/scripts/wallpaper.sh) and when it may move.
// A separate program draws it: live/shell.qml
Singleton {
    id: root

    readonly property var settings: Config.runtime.appearance.background.live
    readonly property string home: Quickshell.env("HOME")

    property string file: ""
    readonly property bool active: file !== "" && Config.initialized && settings.enabled

    // Drawn by the processor (VMware, see hypr/bezel/env.lua): a video takes half of it, so only on an empty desktop
    readonly property bool software: Quickshell.env("LIBGL_ALWAYS_SOFTWARE") === "1"

    // Nobody can see it, or it costs battery
    readonly property bool hidden: Bezel.Ui.locked || Quickshell.screens.every(screen => {
        const workspace = Hyprland.monitorFor(screen)?.activeWorkspace;
        return workspace && (workspace.hasFullscreen || ((settings.pauseUnderWindows || software) && workspace.toplevels.values.length > 0));
    })
    readonly property bool saving: settings.pauseOnBattery && (UPower.onBattery || PowerProfiles.profile === PowerProfile.PowerSaver)
    readonly property bool playing: active && !hidden && !saving

    // ---- Pictures that stand for a video
    readonly property var videoName: /\.(mp4|webm|mkv|mov|m4v|avi|gif)$/i
    readonly property list<string> nameFilters: ["*.jpg", "*.jpeg", "*.png", "*.webp", "*.gif", "*.mp4", "*.webm", "*.mkv", "*.mov", "*.m4v", "*.avi"]
    property int stamp: 0       // goes up when new ones are ready

    function isVideo(path: string): bool {
        return videoName.test(path);
    }
    // A wallpaper of the day is a folder (DayWallpaper.qml): anything here that is no picture and no video
    function isDay(path: string): bool {
        return path !== "" && !isVideo(path) && !/\.(jpe?g|png|webp)$/i.test(path);
    }
    // Something an Image can show, for any wallpaper. The name is the one of still_of() in wallpaper.sh
    function preview(url: string): string {
        const path = decodeURIComponent(url.replace(/^file:\/\//, "").replace(/\?.*$/, ""));
        return isVideo(path) || isDay(path) ? `file://${home}/.cache/wallpaper/stills/${Qt.md5(path)}.jpg?${stamp}` : url;
    }
    function prepare(): void {
        stills.running = true;
    }
    Process {
        id: stills
        command: [root.home + "/.config/hypr/scripts/wallpaper.sh", "stills"]
        onExited: root.stamp++
    }

    // ---- The player
    readonly property string ordersPath: Quickshell.env("XDG_RUNTIME_DIR") + "/bezel-live.json"
    readonly property string orders: JSON.stringify({ file, playing })
    onOrdersChanged: ordersFile.setText(orders)

    FileView {
        id: ordersFile
        path: root.ordersPath
        atomicWrites: false     // the player watches this very file
        printErrors: false
    }
    FileView {
        id: chosen
        path: root.home + "/.local/state/wallpaper-live"
        watchChanges: true
        printErrors: false      // missing until the first video
        onFileChanged: reload()
        onLoaded: root.file = text().trim()
        onLoadFailed: root.file = ""
    }

    property int failures: 0
    onActiveChanged: failures = 0
    Process {
        id: player
        // ends with the shell, also when the shell crashes
        command: ["setpriv", "--pdeathsig", "TERM", "quickshell", "-p", Quickshell.shellPath("live/shell.qml")]
        environment: ({ BEZEL_LIVE_ORDERS: root.ordersPath })
        running: false
        onStarted: calm.restart()
        onExited: {
            calm.stop();
            root.failures++;
        }
    }
    Timer { id: calm; interval: 60000; onTriggered: root.failures = 0 }
    // Starts it, stops it, and after three crashes in a row leaves the still picture alone
    Timer {
        interval: 700
        running: player.running !== root.active && (!root.active || root.failures < 3)
        repeat: true
        onTriggered: player.running = root.active
    }
}
