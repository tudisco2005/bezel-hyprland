import QtQuick
import QtMultimedia
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

// Plays the animated wallpaper, on every monitor, above the still picture of awww and below everything else.
// A program of its own: a video that brings the decoder down must not take the lock screen with it.
// Started, fed and stopped by darci/services/LiveWallpaper.qml.
ShellRoot {
    id: root

    property string file: ""
    property bool playing: false

    FileView {
        id: orders
        path: Quickshell.env("BEZEL_LIVE_ORDERS")
        watchChanges: true
        blockLoading: true
        onFileChanged: reload()
        onLoaded: root.obey()
    }
    function obey(): void {
        try {
            const order = JSON.parse(orders.text());
            file = order.file;
            playing = order.playing;
        } catch (e) {}      // half written: the rest is about to come
    }

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: win
            required property var modelData
            property string source: ""      // follows root.file, after the transition of awww
            property bool seen: false       // the first frame is there

            screen: modelData
            color: "transparent"
            WlrLayershell.layer: WlrLayer.Background
            WlrLayershell.namespace: "bezel-live"
            exclusionMode: ExclusionMode.Ignore
            anchors { top: true; bottom: true; left: true; right: true }
            mask: Region {}

            readonly property string wanted: root.file
            onWantedChanged: {
                seen = false;
                source = "";
                start.restart();
            }
            Timer { id: start; interval: 1400; running: true; onTriggered: win.source = win.wanted }

            MediaPlayer {
                id: player
                source: win.source ? "file://" + win.source.split("/").map(encodeURIComponent).join("/") : ""
                videoOutput: output
                loops: MediaPlayer.Infinite
                // no audioOutput: the sound is not even decoded
                readonly property bool go: root.playing && mediaStatus >= MediaPlayer.LoadedMedia && mediaStatus !== MediaPlayer.InvalidMedia
                // the first frame also while paused, to have something to show
                onGoChanged: go ? play() : seen ? pause() : undefined
                readonly property bool seen: win.seen
                onSeenChanged: if (seen && !go) pause()
                onMediaStatusChanged: if (mediaStatus === MediaPlayer.LoadedMedia && !go) play()
                onErrorOccurred: (error, text) => console.warn("wallpaper:", text)
            }
            VideoOutput {
                id: output
                anchors.fill: parent
                fillMode: VideoOutput.PreserveAspectCrop
                opacity: win.seen ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 400 } }
            }
            Connections {
                target: output.videoSink
                enabled: !win.seen && win.source !== ""
                function onVideoFrameChanged(): void { win.seen = true; }
            }
        }
    }
}
