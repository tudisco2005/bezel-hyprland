import QtQuick
import QtQuick.Layouts
import qs.darci.common
import qs.darci.services

// Languages of the keyboard, one click to change
ColumnLayout {
    id: root

    readonly property int contentWidth: 230
    spacing: 2

    Label { Layout.preferredWidth: root.contentWidth; Layout.bottomMargin: 6; text: "Keyboard"; color: Theme.dim }

    Repeater {
        model: KeyLayout.codes
        MouseArea {
            id: row
            required property int index
            required property string modelData
            readonly property bool active: index === KeyLayout.active

            Layout.preferredWidth: root.contentWidth
            implicitHeight: 36
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: KeyLayout.choose(index)

            Rectangle {
                anchors.fill: parent
                anchors.leftMargin: -8
                anchors.rightMargin: -8
                radius: 10
                color: row.active ? Theme.raiseMore : Theme.raise
                opacity: row.active || row.containsMouse ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 120 } }
            }
            Numeral { width: 34; height: parent.height; text: row.modelData.toUpperCase(); color: row.active ? Theme.coral : Theme.dim }
            Label { x: 40; height: parent.height; text: KeyLayout.name(row.modelData) }
            Glyph { anchors.right: parent.right; height: parent.height; visible: row.active; text: "󰄬"; color: Theme.coral }
        }
    }

    Label {
        Layout.topMargin: 6
        text: "SUPER+K for the next one"
        color: Theme.dim
        font.pixelSize: 12
        font.weight: Font.Normal
    }
}
