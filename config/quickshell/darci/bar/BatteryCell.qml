import QtQuick
import qs.darci.common
import qs.darci.services

// Battery drawn to scale: the fill is the real charge level, the number is written on it
Item {
    id: root

    property int percent: Battery.percent
    property bool number: false

    readonly property color tint: Battery.critical ? Theme.coral : Battery.low ? Theme.amber : Theme.water

    implicitWidth: shell.width + 1 + knob.width
    implicitHeight: shell.height

    component Figure: Numeral {
        width: shell.width
        height: shell.height
        horizontalAlignment: Text.AlignHCenter
        text: root.percent
        font.pixelSize: Theme.bar(11)
        font.weight: Font.Bold
    }

    Rectangle {
        id: shell
        width: Theme.bar(root.number ? 32 : 25)
        height: Theme.bar(15)
        radius: Theme.bar(5)
        color: "transparent"
        border.width: 1
        border.color: Theme.dim
    }
    Figure { visible: root.number; color: Theme.text }

    // The fill covers the light number with a dark one, so it can be read over both halves
    Item {
        x: 2
        y: 2
        width: Math.max(3, (shell.width - 4) * Math.min(100, root.percent) / 100)
        height: shell.height - 4
        clip: true
        Behavior on width { NumberAnimation { duration: 300 } }

        Rectangle {
            width: shell.width - 4
            height: parent.height
            radius: shell.radius - 2
            color: root.tint
        }
        Figure { x: -2; y: -2; visible: root.number; color: Theme.ink }
    }

    Rectangle {
        id: knob
        x: shell.width + 1
        anchors.verticalCenter: shell.verticalCenter
        width: 2
        height: Theme.bar(5)
        radius: 1
        color: Theme.dim
    }
}
