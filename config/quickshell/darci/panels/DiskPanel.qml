import QtQuick
import QtQuick.Layouts
import qs.darci.common
import qs.darci.services

// Space left on every disk and stick
ColumnLayout {
    id: root

    readonly property int contentWidth: 320
    spacing: 16

    Component.onCompleted: Disks.refresh()

    Repeater {
        model: Disks.disks

        Item {
            id: disk
            required property var modelData
            readonly property bool full: Disks.limit < 100 && modelData.percent >= Disks.limit
            readonly property color tint: full ? Theme.alarm(modelData.percent, Disks.limit) : Theme.water

            Layout.preferredWidth: root.contentWidth
            implicitHeight: 50

            Glyph { id: icon; height: 20; text: disk.modelData.stick ? "󰕓" : "󰋊"; color: disk.tint }
            Label {
                anchors.left: icon.right
                anchors.leftMargin: 9
                anchors.right: percent.left
                anchors.rightMargin: 9
                height: 20
                text: disk.modelData.name
                elide: Text.ElideMiddle
            }
            Numeral { id: percent; anchors.right: parent.right; height: 20; text: `${Math.floor(disk.modelData.percent)}%`; color: disk.full ? disk.tint : Theme.text }

            Rectangle {
                y: 26
                width: parent.width
                height: 4
                radius: 2
                color: Theme.raiseMore
                Rectangle {
                    width: Math.max(4, parent.width * disk.modelData.percent / 100)
                    height: 4
                    radius: 2
                    color: disk.tint
                }
            }
            Label {
                y: 34
                text: `${Format.size(disk.modelData.free)} free of ${Format.size(disk.modelData.size)}`
                color: Theme.dim
                font.pixelSize: 12
                font.weight: Font.Normal
            }
        }
    }
}
