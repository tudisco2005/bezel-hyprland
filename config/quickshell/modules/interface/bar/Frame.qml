import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.bezel.config
import qs.bezel.components

// The bezel frame: thin strips left, right and bottom, the bar closes it at the top. Its rounded inner
// corners round the outer window corners. Strips instead of a fullscreen window: very cheap.
Scope {
    id: root
    required property var screen
    readonly property int t: Theme.size.frame
    readonly property int side: Theme.size.frameSide
    readonly property int r: Theme.size.frameRadius

    component Strip: PanelWindow {
        screen: root.screen
        color: "transparent"
        mask: Region {}      // no mouse input: clicks go to the windows
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.namespace: "quickshell-frame"
    }

    Strip {
        anchors { left: true; top: true; bottom: true }
        implicitWidth: root.side
        exclusiveZone: root.side
        Rectangle { anchors.fill: parent; color: Theme.m.barGlass }
    }
    Strip {
        anchors { right: true; top: true; bottom: true }
        implicitWidth: root.side
        exclusiveZone: root.side
        Rectangle { anchors.fill: parent; color: Theme.m.barGlass }
    }
    // bottom, with the two lower corners
    Strip {
        anchors { bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        implicitHeight: root.t + root.r
        Rectangle { y: root.r; width: parent.width; height: root.t; color: Theme.m.barGlass }
        Fillet { x: root.side; y: 0; r: root.r; corner: "bl"; color: Theme.m.barGlass }
        Fillet { x: parent.width - root.side - root.r; y: 0; r: root.r; corner: "br"; color: Theme.m.barGlass }
    }
    // reserves the space of the bottom strip (the strip itself is taller: it holds the corners)
    Strip {
        anchors { bottom: true; left: true; right: true }
        implicitHeight: 1
        exclusiveZone: root.t
    }
    // the two upper corners, right below the bar
    Strip {
        anchors { top: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        margins.top: Theme.size.barHeight
        implicitHeight: root.r
        Fillet { x: root.side; y: 0; r: root.r; corner: "tl"; color: Theme.m.barGlass }
        Fillet { x: parent.width - root.side - root.r; y: 0; r: root.r; corner: "tr"; color: Theme.m.barGlass }
    }
}
