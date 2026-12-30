import QtQuick
pragma Singleton
pragma ComponentBehavior: Bound
import Quickshell

Singleton {
    id: root
    property QtObject visiblility
    property QtObject states

    visiblility: QtObject {
        property bool sidebarRight: false   // no right sidebar here (the bar panels replace it); dock and background read it
        property bool sidebarLeft: false
        // Widths used by the dock to shift away from open sidebars
        property int sidebarLeftWidth: 480
        property int sidebarRightWidth: 0
    }

    states: QtObject {
        property bool settingsOpen: false
        property bool intelligenceWindowOpen: false
    }

}
