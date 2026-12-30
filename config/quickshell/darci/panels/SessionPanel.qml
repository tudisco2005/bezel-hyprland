import QtQuick
import Quickshell
import qs.darci.common

// Lock, suspend, log out, restart, shut down. The last three end the session: they have to be held.
Column {
    id: root
    spacing: 12

    function script(what: string): var {
        return [Quickshell.env("HOME") + "/.config/hypr/scripts/session.sh", what];
    }

    Row {
        spacing: 8

        component SessionButton: Column {
            id: button
            property alias icon: action.icon
            property alias hold: action.hold
            property string name
            property var command: []
            width: 72
            spacing: 7

            ActionButton {
                id: action
                width: parent.width
                height: 50
                iconSize: 21
                onTriggered: {
                    Panels.close();
                    Quickshell.execDetached(button.command);
                }
            }
            Label {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: button.name
                font.pixelSize: 11
                color: action.hovered ? Theme.text : Theme.dim
            }
        }

        SessionButton { icon: "󰌾"; name: "Lock"; command: ["loginctl", "lock-session"] }
        SessionButton { icon: "󰤄"; name: "Suspend"; command: ["systemctl", "suspend"] }
        SessionButton { icon: "󰍃"; name: "Log out"; hold: true; command: root.script("logout") }
        SessionButton { icon: "󰜉"; name: "Restart"; hold: true; command: root.script("reboot") }
        SessionButton { icon: "󰐥"; name: "Shut down"; hold: true; command: root.script("poweroff") }
    }

    Label {
        anchors.horizontalCenter: parent.horizontalCenter
        text: "Hold log out, restart or shut down to confirm"
        font.pixelSize: 11
        font.weight: Font.Normal
        color: Theme.faint
    }
}
