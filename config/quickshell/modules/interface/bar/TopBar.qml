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

// The bar at the top. Left: launcher and the app in front. Middle: workspaces with the icons of their apps.
// Right: what is playing, tray, status icons, weather, date and time, session at the very end.
// Everything else hangs down from it as a panel (darci/panels), joined to bar and frame.
PanelWindow {
    id: bar

    required property var modelData
    readonly property var workspace: Hyprland.monitorFor(screen)?.activeWorkspace ?? null
    readonly property bool emptyWorkspace: !workspace || workspace.toplevels.values.length === 0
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
        anchors.leftMargin: Theme.frame
        height: parent.height
        spacing: 8

        // Left click: launcher. Right click: the nucleus sidebar (assistant, system, wallpapers)
        BarItem {
            padding: 9
            open: Bezel.Ui.panel === "launcher"
            onClicked: {
                Bezel.Ui.launcherMode = "apps";
                Bezel.Ui.toggle("launcher");
            }
            onRightClicked: Globals.visiblility.sidebarLeft = !Globals.visiblility.sidebarLeft
            Glyph { height: parent.height; text: "󰣇"; font.pixelSize: 17; color: Theme.coral }
        }

        ActiveWindow {
            empty: bar.emptyWorkspace
            maxWidth: Math.max(60, Math.min(360, strip.x - left.x - x - 16))
            open: bar.panel === "usage"
            onClicked: bar.toggle("usage")
        }
    }

    // In the middle of the screen, whatever is on its sides
    WorkspaceStrip {
        id: strip
        anchors.horizontalCenter: parent.horizontalCenter
        activeId: bar.workspace?.id ?? 1
        compact: bar.width < 1100
        open: bar.panel === "map"
        onMapRequested: bar.toggle("map")
    }

    StatusRow {
        id: status
        anchors.right: parent.right
        anchors.rightMargin: Theme.frame
        bar: bar
        panel: bar.panel
        room: bar.width - strip.x - strip.width - 30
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
        content: Component { MapPanel { activeId: bar.workspace?.id ?? 1; monitor: Hyprland.monitorFor(bar.screen) } }
    }
    Drop {
        name: "time"
        bar: bar
        side: Qt.AlignRight
        content: Component { TimePanel {} }
    }
    Drop {
        name: "audio"
        bar: bar
        side: Qt.AlignRight
        content: Component { AudioPanel {} }
    }
    Drop {
        name: "system"
        bar: bar
        side: Qt.AlignRight
        content: Component { SystemPanel {} }
    }
    Drop {
        name: "media"
        bar: bar
        side: Qt.AlignRight
        content: Component { MediaPanel {} }
        backdrop: Component { ArtGlow {} }
    }
    Drop {
        name: "network"
        bar: bar
        side: Qt.AlignRight
        content: Component { NetworkPanel {} }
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
