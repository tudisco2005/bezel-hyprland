import QtQuick
import Quickshell.Wayland
import Quickshell.Widgets
import qs.darci.common
import qs.darci.services

// Icon and name of the app in front. Opens the screen time panel.
BarItem {
    id: root

    property bool empty: false
    property real maxWidth: 400

    readonly property var window: empty ? null : ToplevelManager.activeToplevel
    readonly property string appId: window?.appId ?? ""

    spacing: Theme.bar(7)
    padding: Theme.bar(6)

    IconImage {
        id: icon
        visible: source != ""
        implicitSize: Theme.bar(16)
        anchors.verticalCenter: parent.verticalCenter
        source: Apps.icon(root.appId)
    }
    Label {
        font.pixelSize: Theme.bar(13)
        height: parent.height
        width: Math.min(implicitWidth, root.maxWidth - 2 * root.padding - (icon.visible ? icon.width + root.spacing : 0))
        text: root.window ? (Apps.name(root.appId) || "?") : "Desktop"
        elide: Text.ElideRight
    }
}
