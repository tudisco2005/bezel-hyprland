import QtQuick
import QtQuick.Layouts
import qs.darci.common
import qs.darci.services

// Weather now, or of the day that is chosen in the calendar. The place can be clicked to change it.
ColumnLayout {
    id: root

    property string date        // "2026-12-31"
    property string today
    signal moved(int days)
    signal back                 // to today

    readonly property bool isToday: date === today
    readonly property var day: Weather.day(date)
    readonly property var weather: isToday ? Weather.now : day
    readonly property string last: Weather.days[Weather.days.length - 1]?.date ?? today

    // what has fallen, for the days that have gone by; the chance of rain for the others
    readonly property bool measured: date < today && weather !== null
    readonly property real amount: weather?.amount ?? 0

    spacing: 0
    Component.onCompleted: Weather.refresh()

    // The place is only known a moment after the shell has started
    Connections {
        target: Weather
        function onPlaceChanged(): void { Weather.refresh(); }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 0

        ActionButton {
            framed: false
            implicitWidth: 30
            implicitHeight: 28
            icon: "󰅁"
            onTriggered: root.moved(-1)
        }
        Label {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            text: root.isToday ? "Now" : root.date ? new Date(`${root.date}T12:00`).toLocaleDateString(Theme.locale, "ddd d MMMM") : ""
            font.capitalization: Font.Capitalize
            font.weight: Font.DemiBold
            MouseArea { anchors.fill: parent; enabled: !root.isToday; cursorShape: Qt.PointingHandCursor; onClicked: root.back() }
        }
        ActionButton {
            framed: false
            implicitWidth: 30
            implicitHeight: 28
            icon: "󰅂"
            enabled: root.date < root.last
            opacity: enabled ? 1 : 0.35
            onTriggered: root.moved(1)
        }
    }

    RowLayout {
        Layout.topMargin: 22
        Layout.alignment: Qt.AlignHCenter
        spacing: 16

        Glyph {
            visible: root.weather !== null
            text: root.weather ? Weather.icon(root.weather.code, root.weather.isDay) : ""
            font.pixelSize: 56
            color: Theme.peak
        }
        Numeral {
            text: root.weather ? `${Math.round(root.weather.temperature)}°` : "–"
            font.pixelSize: 64
        }
    }
    Label {
        Layout.alignment: Qt.AlignHCenter
        text: root.weather ? Weather.kind(root.weather.code).name : root.date > root.last ? "Too far for a forecast" : Weather.problem || "Loading"
        font.pixelSize: 14
    }

    // Lowest and highest, sunrise and sunset
    Row {
        Layout.alignment: Qt.AlignHCenter
        Layout.topMargin: 4
        spacing: 6
        opacity: root.day ? 1 : 0
        component Small: Label { color: Theme.dim; font.pixelSize: 12 }
        Small { text: `${Math.round(root.day?.low ?? 0)}° / ${Math.round(root.day?.temperature ?? 0)}°` }
        Glyph { height: parent.height; text: "󰖜"; font.pixelSize: 13; color: Theme.amber; leftPadding: 8 }
        Small { text: root.day?.sunrise ?? "" }
        Glyph { height: parent.height; text: "󰖛"; font.pixelSize: 13; color: Theme.coral; leftPadding: 4 }
        Small { text: root.day?.sunset ?? "" }
    }

    Item {
        Layout.topMargin: 2
        Layout.fillWidth: true
        implicitHeight: 24

        Label {
            anchors.centerIn: parent
            visible: !field.visible
            text: Weather.place?.name ?? "Choose a place"
            color: placeMouse.containsMouse ? Theme.text : Theme.dim
            font.underline: placeMouse.containsMouse
            MouseArea {
                id: placeMouse
                anchors.fill: parent
                anchors.margins: -4
                hoverEnabled: true
                onClicked: { field.text = ""; field.visible = true; field.forceActiveFocus(); }
            }
        }
        // Enter looks the city up, an empty field goes back to the time zone
        Field {
            id: field
            anchors.fill: parent
            visible: false
            placeholder: "City"
            onAccepted: { Weather.choose(text); visible = false; }
            onCancelled: visible = false
        }
    }

    Item { Layout.fillHeight: true; Layout.minimumHeight: 22 }

    RowLayout {
        spacing: 10

        component Gauge: Column {
            id: gauge
            property string icon
            property string name
            property alias value: ring.value
            property alias tint: ring.tint
            property alias figure: figure.text
            spacing: 8
            Ring {
                id: ring
                Numeral { id: figure; anchors.centerIn: parent; font.pixelSize: 12 }
            }
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 4
                Glyph { text: gauge.icon; font.pixelSize: 12; color: Theme.dim; anchors.verticalCenter: parent.verticalCenter }
                Label { text: gauge.name; font.pixelSize: 11; color: Theme.dim }
            }
        }

        // 20 m/s is a full gale
        Gauge { icon: "󰖝"; name: "Wind"; value: (root.weather?.wind ?? 0) / 20; figure: root.weather ? `${Math.round(root.weather.wind)} m/s` : "" }
        Gauge { icon: "󰖎"; name: "Humid"; value: (root.weather?.humidity ?? 0) / 100; figure: root.weather ? `${Math.round(root.weather.humidity)}%` : "" }
        Gauge { icon: "󰖌"; name: "Rain"; value: root.measured ? root.amount / 20 : (root.weather?.rain ?? 0) / 100
            figure: root.measured ? `${root.amount < 10 ? root.amount.toFixed(1) : Math.round(root.amount)} mm` : root.weather ? `${Math.round(root.weather.rain ?? 0)}%` : "" }
        // From -10 to 35 degrees
        Gauge { icon: "󰔏"; name: "Feels"; tint: Theme.amber; value: ((root.weather?.feels ?? -10) + 10) / 45; figure: root.weather ? `${Math.round(root.weather.feels)}°` : "" }
    }
}
