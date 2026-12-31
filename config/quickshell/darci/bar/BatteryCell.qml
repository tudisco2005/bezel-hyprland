import QtQuick
import qs.darci.common
import qs.darci.services

// Battery drawn to scale: the fill is the real charge level
Item {
    id: root

    property int percent: Battery.percent

    implicitWidth: shell.width + 2
    implicitHeight: shell.height

    Rectangle {
        id: shell
        width: Theme.bar(23)
        height: Theme.bar(11)
        radius: 4
        color: "transparent"
        border.width: 1
        border.color: Theme.faint

        Rectangle {
            x: 2
            y: 2
            width: Math.max(2, (shell.width - 4) * root.percent / 100)
            height: shell.height - 4
            radius: 2
            color: Battery.critical ? Theme.coral : Battery.low ? Theme.amber : Battery.plugged ? Theme.water : Theme.text
            Behavior on width { NumberAnimation { duration: 300 } }
        }
    }
    Rectangle {
        x: shell.width + 0.5
        y: (shell.height - height) / 2
        width: 1.5
        height: 3
        radius: 0.75
        color: Theme.faint
    }
}
