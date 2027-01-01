import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Widgets

// A panel that is let down from the bar. Closes on Escape or a click elsewhere.
PanelWindow {
    id: root

    required property string name
    required property var bar
    property int side: Qt.AlignHCenter   // AlignLeft, AlignHCenter or AlignRight
    property real at: -1                 // x on the bar to hang under instead, as a small popup
    property int padding: Theme.panelPadding
    property Component content
    property Component backdrop: Component { Orbs {} }   // behind the content, out to the edges

    readonly property bool shown: Panels.current === name && Panels.screenName === bar.modelData.name
    property real reveal: 0
    property real clarity: 1    // of the content, fades in when the panel takes the place of another one
    // From one panel to the next: the old one is gone at once and the new one is there at full size, only its
    // content fades in. Two panels rolling at the same time were visible through each other.
    onShownChanged: {
        settled = false;
        if (shown) {
            Panels.open = root;
            settle.restart();
        }
        roll.stop();
        appear.stop();
        clarity = 1;
        if (Panels.switching || (!shown && Panels.current !== "")) {
            reveal = shown ? 1 : 0;
            if (shown) {
                clarity = 0;
                appear.start();
            }
        } else {
            roll.to = shown ? 1 : 0;
            roll.duration = shown ? 280 : 150;
            roll.easing.type = shown ? Easing.OutQuint : Easing.InCubic;
            roll.start();
        }
    }
    // The panel before it lets go of the mouse only now. Taking it at the same moment would count as a click elsewhere,
    // and this one would close right after it has opened
    property bool settled: false
    Timer { id: settle; interval: 120; onTriggered: root.settled = root.shown }
    NumberAnimation { id: roll; target: root; property: "reveal" }
    NumberAnimation { id: appear; target: root; property: "clarity"; to: 1; duration: 160; easing.type: Easing.OutCubic }

    readonly property bool hanging: at >= 0
    readonly property bool joinLeft: hanging || side !== Qt.AlignLeft
    readonly property bool joinRight: hanging || side !== Qt.AlignRight
    readonly property int foot: joinLeft && joinRight ? 0 : Theme.joinRadius   // room for the corner that flows into the frame
    readonly property real drop: (height - 1 - foot) * reveal

    screen: bar.screen
    visible: shown || reveal > 0
    color: "transparent"
    WlrLayershell.namespace: "quickshell-bar"
    WlrLayershell.keyboardFocus: shown ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    anchors {
        top: true
        left: root.hanging || root.side === Qt.AlignLeft
        right: !root.hanging && root.side === Qt.AlignRight
    }
    margins.top: Theme.barHeight
    mask: Region { width: root.width; height: Math.max(0, root.drop) }
    margins.left: root.hanging ? Math.max(0, Math.min(bar.width - implicitWidth, root.at - implicitWidth / 2)) : 0
    implicitWidth: Math.max(1, loader.implicitWidth + 2 * padding + (joinLeft ? Theme.joinRadius : 0) + (joinRight ? Theme.joinRadius : 0))
    implicitHeight: Math.max(1, loader.implicitHeight + 2 * padding + 1 + foot)

    HyprlandFocusGrab {
        active: root.shown && root.settled && !Panels.byHover   // opened by the mouse alone: typing still goes to the window
        windows: [root, root.bar]
        onCleared: Panels.close()
    }

    Curtain {
        width: parent.width
        height: parent.height
        joinLeft: root.joinLeft
        joinRight: root.joinRight
        drop: root.drop
    }

    ClippingRectangle {
        x: root.joinLeft ? Theme.joinRadius : 0
        width: parent.width - x - (root.joinRight ? Theme.joinRadius : 0)
        height: Math.max(0, root.drop)
        color: "transparent"
        bottomLeftRadius: root.joinLeft ? Math.min(Theme.panelRadius, height / 2) : 0
        bottomRightRadius: root.joinRight ? Math.min(Theme.panelRadius, height / 2) : 0

        Loader {
            width: parent.width
            height: root.height - 1 - root.foot
            active: root.visible
            opacity: root.reveal
            sourceComponent: root.backdrop
        }
    }

    Item {
        width: parent.width
        height: Math.max(0, root.drop)
        clip: true
        focus: true
        // only while it is the open one: a hidden panel must not count as "the mouse is still on it"
        HoverHandler { enabled: root.shown; onHoveredChanged: Panels.hoverPanel = hovered }
        // used, not only looked at: it stays open until Escape or a click elsewhere
        PointHandler { onActiveChanged: if (active) Panels.byHover = false }
        Component.onDestruction: Panels.hoverPanel = false
        Keys.onEscapePressed: Panels.close()

        Loader {
            id: loader
            active: root.visible
            x: root.padding + (root.joinLeft ? Theme.joinRadius : 0)
            y: root.padding - (1 - root.reveal) * 24
            opacity: root.reveal * root.clarity
            sourceComponent: root.content
        }
    }
}
