import QtQuick
import Quickshell
import qs.darci.bar
import qs.darci.common
import qs.services as Nucleus

// Coloured dots while something uses the microphone (green), the camera (orange), the location (blue)
// or shares the screen (purple). The apps are listed below while the mouse is on them.
BarItem {
    id: root

    padding: Theme.bar(7)

    Repeater {
        model: Nucleus.Privacy.active
        Rectangle {
            required property var modelData
            anchors.verticalCenter: parent?.verticalCenter
            width: Theme.bar(7)
            height: Theme.bar(7)
            radius: width / 2
            color: modelData.color
        }
    }

    PopupWindow {
        visible: root.hovered && root.visible
        color: "transparent"
        implicitWidth: list.implicitWidth + 28
        implicitHeight: list.implicitHeight + 20
        anchor.item: root
        anchor.rect.x: root.width / 2 - width / 2
        anchor.rect.y: Theme.barHeight + 6

        Rectangle {
            anchors.fill: parent
            radius: 10
            color: Theme.ink
            border.width: 1
            border.color: Theme.hairline

            Column {
                id: list
                anchors.centerIn: parent
                spacing: 4
                Repeater {
                    // "Mic: obs | Cam: off | …": only what is on
                    model: Nucleus.Privacy.details.split("|").map((text, i) => ({ text: text.trim(), kind: Nucleus.Privacy.kinds[i] }))
                        .filter(entry => entry.kind && Nucleus.Privacy.on[entry.kind.key])
                    Row {
                        id: line
                        required property var modelData
                        spacing: 8
                        Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 7; height: 7; radius: 3.5; color: line.modelData.kind.color }
                        Label { text: line.modelData.text.replace(/: off$/, "") ; font.pixelSize: 12 }
                    }
                }
            }
        }
    }
}
