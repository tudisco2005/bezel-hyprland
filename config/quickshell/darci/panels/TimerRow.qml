import QtQuick
import QtQuick.Layouts
import qs.darci.common
import qs.darci.services

// Timer: minutes are added with the buttons or by scrolling on the time. The eye shows or hides it in the bar.
ColumnLayout {
    id: root
    spacing: 8

    RowLayout {
        Layout.fillWidth: true
        spacing: 8

        Column {
            Layout.fillWidth: true
            Layout.leftMargin: 4
            Numeral {
                text: Format.clock(Countdown.seconds)
                font.pixelSize: 22
                color: Countdown.running ? Theme.amber : Countdown.active ? Theme.text : Theme.faint
                StepWheel { onStepped: direction => Countdown.add(direction) }
            }
            Label {
                text: Countdown.running ? `Rings at ${Qt.formatDateTime(new Date(Store.timerEnd), "HH:mm")}` : Countdown.active ? "Timer, paused" : "Timer"
                color: Theme.dim
                font.pixelSize: 12
                font.weight: Font.Normal
            }
        }
        ActionButton {
            framed: false
            implicitWidth: 34
            icon: Store.timerInBar ? "󰈈" : "󰈉"
            tint: Store.timerInBar ? Theme.text : Theme.faint
            onTriggered: Store.timerInBar = !Store.timerInBar
        }
        ActionButton { visible: Countdown.active; icon: "󰑐"; onTriggered: Countdown.reset() }
        ActionButton {
            icon: Countdown.running ? "󰏤" : "󰐊"
            iconSize: 22
            opacity: Countdown.active ? 1 : 0.4
            onTriggered: Countdown.toggle()
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 6
        Repeater {
            model: [1, 5, 10, 30]
            Rectangle {
                id: chip
                required property int modelData
                Layout.fillWidth: true
                implicitHeight: 28
                radius: 9
                color: chipMouse.containsMouse ? Theme.raiseMore : Theme.raise
                Label { anchors.centerIn: parent; text: `+${chip.modelData} min`; font.pixelSize: 12 }
                MouseArea { id: chipMouse; anchors.fill: parent; hoverEnabled: true; onClicked: Countdown.add(chip.modelData) }
            }
        }
    }
}
