import QtQuick
import QtQuick.Layouts
import Quickshell.Services.UPower as Power
import qs.darci.common
import qs.darci.services

// Battery: how much is left, power profile and brightness
ColumnLayout {
    id: root

    readonly property int contentWidth: 336
    readonly property color level: Battery.critical ? Theme.coral : Battery.low ? Theme.amber : Theme.water

    spacing: 0

    // Time left in the corner, power draw in the other one
    Item {
        Layout.fillWidth: true
        visible: Battery.present
        implicitHeight: 46

        component Digits: Rectangle {
            property alias value: digits.text
            property alias unit: unitLabel.text
            width: 44
            height: 46
            radius: 11
            color: Theme.raise
            Numeral { id: digits; anchors.horizontalCenter: parent.horizontalCenter; y: 5; font.pixelSize: 18 }
            Label { id: unitLabel; anchors.horizontalCenter: parent.horizontalCenter; y: 27; font.pixelSize: 10; color: Theme.dim }
        }

        Row {
            visible: Battery.secondsLeft > 0
            spacing: 6
            Digits { value: String(Math.floor(Battery.secondsLeft / 3600)).padStart(2, "0"); unit: "h" }
            Digits { value: String(Math.floor(Battery.secondsLeft / 60) % 60).padStart(2, "0"); unit: "min" }
            Label {
                leftPadding: 4
                height: 46
                text: Battery.charging ? "until full" : "left"
                color: Theme.dim
            }
        }
        Numeral {
            anchors.right: parent.right
            height: 46
            text: Battery.draw
            color: Theme.dim
        }
    }

    Item {
        visible: Battery.present
        Layout.alignment: Qt.AlignHCenter
        Layout.topMargin: 14
        Layout.bottomMargin: 22
        implicitWidth: 196
        implicitHeight: 196

        // Halo, breathes while charging
        Rectangle {
            anchors.centerIn: parent
            width: 196 + 36
            height: width
            radius: width / 2
            color: root.level
            opacity: 0.07
            SequentialAnimation on scale {
                running: Battery.charging
                loops: Animation.Infinite
                NumberAnimation { to: 1.06; duration: 1600; easing.type: Easing.InOutSine }
                NumberAnimation { to: 1; duration: 1600; easing.type: Easing.InOutSine }
            }
        }

        Ring {
            anchors.fill: parent
            thickness: 11
            track: Theme.raise
            tint: root.level
            value: Battery.percent / 100

            Column {
                anchors.centerIn: parent
                spacing: 2

                Numeral {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: `${Battery.percent}%`
                    font.pixelSize: 46
                    color: Battery.critical ? Theme.coral : Battery.low ? Theme.amber : Theme.text
                }
                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: 5
                    Glyph { visible: Battery.plugged; anchors.verticalCenter: parent.verticalCenter; text: "󰚥"; color: Theme.dim; font.pixelSize: 13 }
                    Label {
                        text: Battery.full ? "Full" : Battery.charging ? "Charging" : Battery.plugged ? "Not charging" : "On battery"
                        color: Theme.dim
                    }
                }
            }
        }
    }

    Segments {
        Layout.fillWidth: true
        Layout.topMargin: 14
        options: [
            { value: Power.PowerProfile.PowerSaver, name: "Saver", icon: "󰌪" },
            { value: Power.PowerProfile.Balanced, name: "Balanced", icon: "󰗑" },
            { value: Power.PowerProfile.Performance, name: "Perform", icon: "󰓅" }
        ].filter(o => o.value !== Power.PowerProfile.Performance || Power.PowerProfiles.hasPerformanceProfile)
        value: Power.PowerProfiles.profile
        onPicked: value => Power.PowerProfiles.profile = value
    }

    LevelSlider {
        Layout.preferredWidth: root.contentWidth
        Layout.topMargin: 12
        visible: Brightness.device !== ""
        icon: "󰃠"
        tint: Theme.amber
        percent: Brightness.percent
        onMoved: value => Brightness.set(value)
        onStepped: direction => Brightness.step(direction)
    }
}
