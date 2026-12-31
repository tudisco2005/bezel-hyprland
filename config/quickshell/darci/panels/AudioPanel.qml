import QtQuick
import QtQuick.Layouts
import qs.darci.common
import qs.darci.services

// Volume and microphone, nothing else
ColumnLayout {
    id: root

    readonly property int contentWidth: 336
    spacing: 8

    LevelSlider {
        Layout.preferredWidth: root.contentWidth
        icon: Audio.icon
        percent: Audio.percent
        off: Audio.silent
        onIconClicked: Audio.toggleMute()
        onMoved: value => Audio.setVolume(value, 1)
        onStepped: direction => Audio.step(direction)
    }
    ToggleRow {
        Layout.fillWidth: true
        icon: Audio.icon
        name: "Output"
        status: Audio.muted ? "Muted" : Audio.output
        on: !Audio.muted && Audio.sink !== null
        available: Audio.sink !== null
        onToggled: Audio.toggleMute()
    }
    ToggleRow {
        Layout.fillWidth: true
        icon: Audio.micMuted ? "󰍭" : "󰍬"
        name: "Microphone"
        status: Audio.micMuted ? "Muted" : Audio.source?.description ?? "No input"
        on: !Audio.micMuted && Audio.source !== null
        available: Audio.source !== null
        onToggled: Audio.toggleMic()
    }
}
