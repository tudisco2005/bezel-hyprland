//@ pragma UseQApplication
//@ pragma IconTheme Papirus-Dark
import Quickshell
import QtQuick
import qs.config
import qs.plugins
import qs.bezel
import qs.darci.common
import qs.darci.services as Darci
import Quickshell.Hyprland
import Quickshell.Io
import qs.services
import qs.modules.interface.bar
import qs.modules.interface.background
import qs.modules.interface.launcher
import qs.modules.interface.notifications
import qs.modules.interface.intelligence
import qs.modules.interface.settings
import qs.modules.interface.sidebarLeft
import qs.modules.interface.lockscreen
import qs.modules.interface.dock

ShellRoot {
    id: shellroot

    // Singletons are created lazily. These two must be alive from startup:
    //  - the slideshow (its timer is what rotates the wallpaper)
    //  - the plugin manager (scans/loads installed plugins)
    Component.onCompleted: {
        running.forEach(service => service.objectName);     // a property nobody reads is never worked out, and its services would not start
        WallpaperSlideshow.scanFolder(false)
        PluginManager.refresh()
    }

    // Modules
    LazyLoader {
        id: barLoader
        source: Contracts.bar.source
        active: Contracts.bar.active && ConfigResolver.anyBarEnabled
    }
    LazyLoader {
        id: backgroundLoader
        source: Contracts.background.source
        active: Contracts.background.active && Config.runtime.appearance.background.enabled
    }
    LazyLoader {
        id: launcherLoader
        source: Contracts.launcher.source
        active: Contracts.launcher.active
    }
    LazyLoader {
        id: notificationsLoader
        source: Contracts.notifications.source
        active: Contracts.notifications.active && Config.runtime.notifications.enabled
    }
    LazyLoader {
        id: sidebarLeftLoader
        source: Contracts.sidebarLeft.source
        active: Contracts.sidebarLeft.active
    }
    LazyLoader {
        id: lockScreenLoader
        source: Contracts.lockScreen.source
        active: Contracts.lockScreen.active
    }
    LazyLoader {
        id: dockLoader
        source: Contracts.dock.source
        active: Contracts.dock.active && Config.runtime.dock.enabled
    }

    // The chat window is only created while it is open (it rebuilds its state on open anyway)
    LazyLoader {
        active: Globals.states.intelligenceWindowOpen
        Intelligence { }
    }

    // Services
    Settings       { }
    Ipc            { }
    PluginHost     { }
    WallpaperBridge { }

    // The rest of bezel: desktop widgets, overview, peek, screenshots, admin password
    BezelDesktop { }

    // The setting is for Hyprland: hypr/bezel/shake.lua
    readonly property string shakeToFind: `${Config.runtime.misc.shakeToFind}, ${Config.runtime.misc.shakeSeconds}`
    onShakeToFindChanged: Quickshell.execDetached(["hyprctl", "eval", `if SHAKE_TO_FIND then SHAKE_TO_FIND(${shakeToFind}) end`])

    // Screen time, equalizer, animated wallpaper have to run from the start
    readonly property var running: [Darci.Usage, Darci.Equalizer, Darci.Notifications, Darci.LiveWallpaper, Darci.DayWallpaper]

    // quickshell ipc call panel toggle time|usage|map|audio|system|battery|media|network|power|notifications
    IpcHandler {
        target: "panel"
        function toggle(name: string): void { Panels.toggle(name, Hyprland.focusedMonitor?.name ?? ""); }
        function close(): void { Panels.close(); }
    }
}