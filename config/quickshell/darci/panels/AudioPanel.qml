import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import qs.darci.common
import qs.darci.services

// Volume, microphone, and the volume of each app that is playing
ColumnLayout {
    id: root

    readonly property int contentWidth: 336
    spacing: 8

    Component.onCompleted: Mixer.wanted = true
    Component.onDestruction: Mixer.wanted = false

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

    // ---- Mixer
    Rectangle { Layout.fillWidth: true; Layout.topMargin: 6; implicitHeight: 1; color: Theme.hairline; opacity: 0.5 }
    Label {
        Layout.fillWidth: true
        Layout.topMargin: 2
        text: Mixer.playing.length ? "Playing now" : "No app is playing"
        color: Theme.dim
    }
    ListView {
        id: mixer
        Layout.preferredWidth: root.contentWidth
        implicitHeight: Math.min(contentHeight, 5 * 60)
        visible: count > 0
        clip: true
        spacing: 4
        interactive: contentHeight > height
        boundsBehavior: Flickable.StopAtBounds
        // keeps the rows that stay, so a slider is not taken away from under the mouse
        model: ScriptModel { values: Mixer.playing }

        delegate: Column {
            id: app
            required property var modelData
            readonly property var audio: modelData?.audio ?? null
            readonly property int percent: Math.round((audio?.volume ?? 0) * 100)
            readonly property bool muted: audio?.muted ?? false
            readonly property string title: Mixer.title(modelData)

            function set(value: real): void {
                if (audio)
                    audio.volume = Math.max(0, Math.min(1, value));
            }
            width: mixer.width

            Row {
                width: parent.width
                height: 24
                spacing: 12

                Item {
                    width: 30
                    height: parent.height
                    IconImage { id: icon; anchors.centerIn: parent; implicitSize: 18; visible: source != ""; source: Mixer.icon(app.modelData) }
                    Glyph { anchors.centerIn: parent; visible: !icon.visible; text: "󰎇"; color: Theme.dim }
                }
                Label { id: name; height: parent.height; text: Mixer.name(app.modelData) }
                Label {
                    height: parent.height
                    width: Math.max(0, parent.width - name.width - 54)
                    text: app.title
                    color: Theme.dim
                    font.pixelSize: 12
                    font.weight: Font.Normal
                    elide: Text.ElideRight
                }
            }
            LevelSlider {
                width: parent.width
                icon: Audio.speaker(app.percent, app.muted)
                percent: app.percent
                off: app.muted || app.percent === 0
                onIconClicked: if (app.audio) app.audio.muted = !app.audio.muted
                onMoved: value => app.set(value)
                onStepped: direction => app.set((app.percent + 5 * direction) / 100)
            }
        }
    }
}
