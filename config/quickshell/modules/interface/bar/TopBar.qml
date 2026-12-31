import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.config
import qs.bezel.services as Bezel
import qs.darci.bar
import qs.darci.common
import qs.darci.panels
import qs.darci.services

// The bar at the top. Left: launcher, the app in front, workspaces with the icons of their apps. Middle: date, time and weather.
// Right: what is playing, tray, status icons, session at the very end.
// Everything else hangs down from it as a panel (darci/panels), joined to bar and frame.
PanelWindow {
    id: bar

    required property var modelData
    readonly property var workspace: Hyprland.monitorFor(screen)?.activeWorkspace ?? null
    readonly property bool emptyWorkspace: !workspace || workspace.toplevels.values.length === 0
    readonly property var show: Config.runtime.bar.modules.show
    readonly property string panel: Panels.screenName === screen.name ? Panels.current : ""

    function toggle(name: string): void {
        Bezel.Ui.close();
        Panels.toggle(name, screen.name);
    }

    screen: modelData
    WlrLayershell.namespace: "quickshell-bar"
    WlrLayershell.layer: WlrLayer.Top
    anchors {
        top: true
        left: true
        right: true
    }
    implicitHeight: Theme.barHeight
    exclusiveZone: Theme.barHeight
    color: "transparent"

    Rectangle { anchors.fill: parent; color: Theme.night }

    // Coffee cup on: no lock, no suspend (hypridle respects the inhibitor)
    IdleInhibitor { window: bar; enabled: Bezel.Caffeine.active }

    // The frame has to come after the bar, or its strips would reserve their space first
    LazyLoader {
        active: bar.backingWindowVisible
        Frame { screen: bar.screen }
    }

    Row {
        id: left
        anchors.left: parent.left
        anchors.leftMargin: 8
        height: parent.height
        spacing: Theme.bar(8)

        // Left click: launcher. Right click: the nucleus sidebar (assistant, system, wallpapers)
        BarItem {
            padding: Theme.bar(9)
            open: Bezel.Ui.panel === "launcher"
            onClicked: {
                Bezel.Ui.launcherMode = "apps";
                Bezel.Ui.toggle("launcher");
            }
            onRightClicked: Globals.visiblility.sidebarLeft = !Globals.visiblility.sidebarLeft
            Glyph { height: parent.height; text: "󰣇"; font.pixelSize: Theme.bar(17); color: Theme.coral }
        }

        // The app in front, in a slot that is always as wide: names of different length would push the
        // workspaces around at every change of window
        Item {
            visible: bar.show.appName
            width: bar.width < 1400 ? Theme.bar(120) : Theme.bar(160)
            height: parent.height
            ActiveWindow {
                empty: bar.emptyWorkspace
                maxWidth: parent.width
                open: bar.panel === "usage"
                onClicked: bar.toggle("usage")
            }
        }

        WorkspaceStrip {
            id: strip
            activeId: bar.workspace?.id ?? 1
            compact: left.x + x + fullWidth > clock.x - 12
            open: bar.panel === "map"
            onMapRequested: bar.toggle("map")
        }
    }

    // Date, time and weather. The time itself sits in the exact middle of the screen, whatever the width of
    // date and weather beside it. Opens calendar and weather
    BarItem {
        id: clock
        x: Math.round(bar.width / 2 - padding - time.x - time.width / 2)
        padding: Theme.bar(10)
        spacing: Theme.bar(9)
        open: bar.panel === "time"
        onClicked: bar.toggle("time")

        SystemClock { id: now; precision: bar.show.seconds ? SystemClock.Seconds : SystemClock.Minutes }
        Label {
            font.pixelSize: Theme.bar(13)
            visible: bar.show.date
            height: parent.height
            text: now.date.toLocaleDateString(Theme.locale, "ddd d MMM")
            font.capitalization: Font.Capitalize
            color: Theme.dim
        }
        Numeral {
            id: time
            height: parent.height
            text: Qt.formatDateTime(now.date, bar.show.seconds ? "HH:mm:ss" : "HH:mm")
            font.pixelSize: Theme.bar(15)
            font.weight: Font.Bold
            color: Theme.coral
        }
        // Weather right now
        Glyph {
            height: parent.height
            visible: bar.show.weather && Weather.now !== null
            text: Weather.now ? Weather.icon(Weather.now.code, Weather.now.isDay) : ""
            font.pixelSize: Theme.bar(16)
            color: Theme.water
        }
        Numeral {
            font.pixelSize: Theme.bar(13)
            height: parent.height
            visible: bar.show.weather && Weather.now !== null
            text: Weather.now ? `${Math.round(Weather.now.temperature)}°` : ""
        }
    }

    StatusRow {
        id: status
        anchors.right: parent.right
        anchors.rightMargin: 8
        bar: bar
        panel: bar.panel
        room: bar.width - clock.x - clock.width - 30
        onRequested: name => bar.toggle(name)
    }

    Drop {
        name: "usage"
        bar: bar
        side: Qt.AlignLeft
        content: Component { UsagePanel {} }
    }
    Drop {
        name: "map"
        bar: bar
        side: Qt.AlignLeft
        content: Component { MapPanel { activeId: bar.workspace?.id ?? 1; monitor: Hyprland.monitorFor(bar.screen) } }
    }
    Drop {
        name: "time"
        bar: bar
        content: Component { TimePanel {} }
    }
    Drop {
        name: "audio"
        bar: bar
        side: Qt.AlignRight
        content: Component { AudioPanel {} }
    }
    Drop {
        name: "media"
        bar: bar
        side: Qt.AlignRight
        content: Component { MediaPanel {} }
        backdrop: Component { ArtGlow {} }
    }
    Drop {
        name: "keyboard"
        bar: bar
        side: Qt.AlignRight
        content: Component { KeyboardPanel {} }
    }
    Drop {
        name: "network"
        bar: bar
        side: Qt.AlignRight
        content: Component { NetworkPanel {} }
    }
    Drop {
        name: "traffic"
        bar: bar
        side: Qt.AlignRight
        content: Component { TrafficPanel {} }
    }
    Drop {
        name: "disk"
        bar: bar
        side: Qt.AlignRight
        content: Component { DiskPanel {} }
    }
    Drop {
        name: "heat"
        bar: bar
        side: Qt.AlignRight
        content: Component { HeatPanel {} }
    }
    Drop {
        name: "battery"
        bar: bar
        side: Qt.AlignRight
        content: Component { BatteryPanel {} }
    }
    Drop {
        name: "power"
        bar: bar
        side: Qt.AlignRight
        content: Component { SessionPanel {} }
    }
    Drop {
        name: "notifications"
        bar: bar
        side: Qt.AlignRight
        content: Component { NotificationPanel {} }
    }

    Waterline {
        screen: bar.screen
        surfaceY: (bar.workspace?.hasFullscreen ?? false) ? 0 : Theme.barHeight
        suppressed: ["audio", "battery"].includes(bar.panel)
    }
}
