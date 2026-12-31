import QtQuick
import QtQuick.Layouts
import qs.config
import qs.modules.components
import qs.darci.services as Darci

// City of the weather: type a name, pick one of the places that are found
ColumnLayout {
    id: root
    spacing: Metrics.spacing(8)

    readonly property bool own: !!Darci.Store.weatherPlace?.name

    RowLayout {
        Layout.fillWidth: true
        ColumnLayout {
            Layout.fillWidth: true
            StyledText { text: "City"; font.pixelSize: Metrics.fontSize(16) }
            StyledText {
                Layout.fillWidth: true
                wrapMode: Text.Wrap
                font.pixelSize: Metrics.fontSize(12)
                text: `${Darci.Weather.place?.name ?? "none"}${root.own ? "" : ", from the time zone"}`
            }
        }
        StyledText {
            visible: root.own
            text: "Use the time zone"
            font.pixelSize: Metrics.fontSize(12)
            font.underline: resetMouse.containsMouse
            color: Appearance.m3colors.m3primary
            MouseArea { id: resetMouse; anchors.fill: parent; anchors.margins: -6; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Darci.Store.weatherPlace = ({}) }
        }
    }

    StyledTextField {
        id: field
        Layout.fillWidth: true
        icon: "location_on"
        placeholder: "Search a city"
        onTextChanged: wait.restart()
        onAccepted: {
            if (Darci.Weather.found.length > 0)
                root.pick(Darci.Weather.found[0]);
        }
    }
    Timer { id: wait; interval: 350; onTriggered: Darci.Weather.lookup(field.text) }

    function pick(place: var): void {
        Darci.Weather.use(place);
        field.text = "";
    }

    Repeater {
        model: field.text ? Darci.Weather.found : []
        Rectangle {
            id: row
            required property var modelData
            Layout.fillWidth: true
            implicitHeight: 40
            radius: Metrics.radius(12)
            color: mouse.containsMouse ? Appearance.m3colors.m3surfaceContainerHighest : "transparent"
            StyledText {
                anchors.verticalCenter: parent.verticalCenter
                x: 14
                width: parent.width - 28
                elide: Text.ElideRight
                font.pixelSize: Metrics.fontSize(14)
                text: row.modelData.area ? `${row.modelData.name}  ·  ${row.modelData.area}` : row.modelData.name
            }
            MouseArea { id: mouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.pick(row.modelData) }
        }
    }
}
