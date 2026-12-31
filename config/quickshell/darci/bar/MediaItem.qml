import QtQuick
import Quickshell.Widgets
import qs.darci.common
import qs.darci.services

// What is playing: the cover turns like a record and the bars move with the music.
// Right click plays or pauses.
BarItem {
    id: media

    property real titleWidth: 170
    property bool shown: true   // off in the settings of the bar

    // A paused track stays a minute, so it can be resumed from here
    Timer { id: linger; interval: 60000 }
    Connections {
        target: Media
        function onPlayingChanged(): void {
            if (!Media.playing)
                linger.restart();
        }
    }

    readonly property bool wanted: shown && Media.title !== "" && (Media.playing || linger.running || open)
    property real amplitude: Media.playing ? 1 : 0
    // Ten steps a second. Smooth animations draw the bar again at every frame of the screen, which took more
    // power than everything else together, and at this size nobody sees the difference
    property int beat: 0
    Timer { interval: 100; repeat: true; running: media.visible && Media.playing; onTriggered: media.beat++ }
    Behavior on amplitude { NumberAnimation { duration: 350 } }

    width: wanted ? implicitWidth : 0
    visible: width > 0
    opacity: wanted ? 1 : 0
    clip: true
    spacing: Theme.bar(8)
    onRightClicked: Media.player?.togglePlaying()
    Behavior on width { NumberAnimation { duration: 320; easing.type: Easing.OutQuint } }
    Behavior on opacity { NumberAnimation { duration: 220 } }

    Item {
        width: Theme.bar(18)
        height: parent.height

        ClippingRectangle {
            id: cover
            anchors.centerIn: parent
            width: Theme.bar(18)
            height: Theme.bar(18)
            radius: width / 2
            color: Theme.raiseMore

            rotation: media.beat * 4 % 360      // once around in 9 seconds

            Glyph { anchors.centerIn: parent; text: "󰎇"; font.pixelSize: Theme.bar(11); color: Theme.dim }
            Image {
                anchors.fill: parent
                source: Media.player?.trackArtUrl ?? ""
                sourceSize: Qt.size(40, 40)
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
            }
        }
        // Spindle hole of the record
        Rectangle {
            anchors.centerIn: parent
            width: 4
            height: 4
            radius: 2
            color: Theme.ink
            visible: (Media.player?.trackArtUrl ?? "") !== ""
        }
        Rectangle {
            anchors.centerIn: parent
            width: Theme.bar(20)
            height: Theme.bar(20)
            radius: width / 2
            color: "transparent"
            border.width: 1
            border.color: Media.playing ? Theme.water : Theme.faint
            Behavior on border.color { ColorAnimation { duration: 300 } }
        }
    }

    Label {
        font.pixelSize: Theme.bar(13)
        height: parent.height
        width: Math.min(implicitWidth, media.titleWidth)
        text: Media.artist ? `${Media.title} · ${Media.artist}` : Media.title
        color: Media.playing ? Theme.text : Theme.dim
        elide: Text.ElideRight
        Behavior on color { ColorAnimation { duration: 300 } }
    }

    // Three bars that dance while it plays and lie down when it pauses
    Row {
        height: parent.height
        spacing: 2

        Repeater {
            model: [{ speed: 420, low: 0.25 }, { speed: 300, low: 0.45 }, { speed: 520, low: 0.15 }]

            Item {
                id: bar
                required property var modelData
                // `speed` is half a swing, in milliseconds
                readonly property real bounce: modelData.low + (1 - modelData.low) * (0.5 - 0.5 * Math.cos(Math.PI * media.beat * 100 / modelData.speed))
                width: 2.5
                height: parent.height

                Rectangle {
                    width: parent.width
                    height: 3 + 9 * bar.bounce * media.amplitude
                    y: (parent.height + 12) / 2 - height
                    radius: 1.25
                    color: Media.playing ? Theme.water : Theme.faint
                }
            }
        }
    }
}
