import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import qs.config
import qs.modules.components
import qs.services
import qs.darci.services as Darci

ContentMenu {

    // Monitor being edited (defaults to the first one)
    property string selectedMonitor: ""
    readonly property var monitorNames: Xrandr.monitors.map(m => m.name)
    readonly property string displayName: (selectedMonitor !== "" && monitorNames.indexOf(selectedMonitor) !== -1)
        ? selectedMonitor
        : (monitorNames.length > 0 ? monitorNames[0] : "")
    readonly property bool hasOwnWallpaper: ConfigResolver.hasWallpaperOverride(displayName)

    property var intervalOptions: [{
        "value": 5, "label": "5 minutes"
    },{
        "value": 15, "label": "15 minutes"
    },{
        "value": 30, "label": "30 minutes"
    },{
        "value": 60, "label": "1 hour"
    },{
        "value": 120, "label": "2 hours"
    },{
        "value": 360, "label": "6 hours"
    }]

    function getIntervalIndex(minutes) {
        for (let i = 0; i < intervalOptions.length; i++) {
            if (intervalOptions[i].value === minutes)
                return i
        }
        return 0
    }

    title: "Wallpaper"
    description: "Manage your wallpapers"

    ContentCard {

        ColumnLayout {
            Layout.fillWidth: true
            spacing: Metrics.spacing(16)

            StyledDropDown {
                visible: monitorNames.length > 1
                Layout.fillWidth: true
                label: "Monitor"
                model: monitorNames
                currentIndex: Math.max(0, monitorNames.indexOf(displayName))
                onSelectedIndexChanged: index => selectedMonitor = monitorNames[index]
            }

            ClippingRectangle {
                id: wpContainer

                Layout.fillWidth: true
                Layout.preferredHeight: width * 9 / 16
                Layout.alignment: Qt.AlignHCenter

                radius: Metrics.radius("unsharpenmore")
                color: Appearance.m3colors.m3surfaceContainer
                clip: true

                // What is really on the desktop (drawn by awww, see hypr/scripts/wallpaper.sh)
                Image {
                    id: preview
                    anchors.fill: parent
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    cache: false
                    property int turn: 0
                    source: `file://${Quickshell.env("HOME")}/.local/state/wallpaper?${turn}`

                    readonly property string chosen: ConfigResolver.wallpaper(displayName) + Darci.LiveWallpaper.file
                    onChosenChanged: again.restart()
                    // the script needs a moment to put it in place
                    Timer { id: again; interval: 1500; onTriggered: preview.turn++ }
                }
            }

            StyledText {
                Layout.fillWidth: true
                font.pixelSize: Metrics.fontSize("small")
                color: Appearance.m3colors.m3onSurfaceVariant
                wrapMode: Text.WordWrap
                text: displayName === ""
                    ? "No monitors found."
                    : (hasOwnWallpaper
                        ? displayName + " has its own wallpaper."
                        : displayName + " uses the global wallpaper.")
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Metrics.spacing(12)

                StyledButton {
                    icon: "wallpaper"
                    text: "Change Wallpaper" + (monitorNames.length > 1 ? " (" + displayName + ")" : "")
                    Layout.fillWidth: true
                    enabled: displayName !== ""

                    onClicked: {
                        Quickshell.execDetached([
                            "quickshell", "ipc", "call", "background", "changeFor", displayName
                        ])
                    }
                }

                StyledButton {
                    visible: hasOwnWallpaper
                    icon: "restart_alt"
                    text: "Use Global"
                    secondary: true
                    Layout.preferredWidth: 180

                    onClicked: Config.updateKey(["monitors", displayName, "wallpaper"], undefined)
                }
            }
        }
    }

    ContentCard {

        ColumnLayout {
            Layout.fillWidth: true
            spacing: Metrics.spacing(16)

            StyledText {
                text: "Animated Wallpapers"
                font.pixelSize: Metrics.fontSize("big")
                font.bold: true
            }

            StyledSwitchOption {
                title: "Enabled"
                description: "Play videos and GIFs. Off: only their first frame."
                prefField: "appearance.background.live.enabled"
            }

            StyledSwitchOption {
                title: "Pause on Battery"
                description: "Also with the Saver power profile."
                prefField: "appearance.background.live.pauseOnBattery"
            }

            StyledSwitchOption {
                title: "Pause under Windows"
                description: "Only move on an empty desktop. It always pauses behind a fullscreen window and the lock screen."
                prefField: "appearance.background.live.pauseUnderWindows"
            }
        }
    }

    ContentCard {
        // only the background of nucleus can do it, and awww draws ours
        visible: Config.runtime.appearance.background.enabled

        ColumnLayout {
            Layout.fillWidth: true
            spacing: Metrics.spacing(16)

            StyledText {
                text: "Parallax Effect"
                font.pixelSize: Metrics.fontSize("big")
                font.bold: true
            }

            StyledSwitchOption {
                title: "Enabled"
                description: "Enable or disable wallpaper parallax effect."
                prefField: "appearance.background.parallax.enabled"
            }

            StyledSwitchOption {
                title: "Enabled for Sidebar Left"
                description: "Show parallax when sidebarLeft opens."
                prefField: "appearance.background.parallax.enableSidebarLeft"
            }

            StyledSwitchOption {
                title: "Enabled for Sidebar Right"
                description: "Show parallax when sidebarRight opens."
                prefField: "appearance.background.parallax.enableSidebarRight"
            }

            NumberStepper {
                label: "Zoom Amount"
                description: "Adjust the zoom of the parallax effect."
                prefField: "appearance.background.parallax.zoom"
                step: 0.1
                minimum: 1.10
                maximum: 2
            }
        }
    }

    ContentCard {

        ColumnLayout {
            Layout.fillWidth: true
            spacing: Metrics.spacing(16)

            StyledText {
                text: "Wallpaper Slideshow"
                font.pixelSize: Metrics.fontSize("big")
                font.bold: true
            }

            StyledSwitchOption {
                title: "Enable Slideshow"
                description: "Automatically rotate wallpapers."
                prefField: "appearance.background.slideshow.enabled"
            }

            StyledSwitchOption {
                title: "Include Subfolders"
                description: "Search wallpapers in subfolders."
                prefField: "appearance.background.slideshow.includeSubfolders"
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Metrics.spacing(12)

                ColumnLayout {
                    Layout.fillWidth: true

                    StyledText {
                        text: "Wallpaper Folder"
                        font.pixelSize: Metrics.fontSize("normal")
                    }

                    StyledText {
                        text: Config.runtime.appearance.background.slideshow.folder || "No folder selected"
                        font.pixelSize: Metrics.fontSize("small")
                        color: Appearance.m3colors.m3onSurfaceVariant
                        elide: Text.ElideMiddle
                        Layout.fillWidth: true
                    }
                }

                StyledButton {
                    icon: "folder_open"
                    text: "Browse"
                    onClicked: folderPickerProc.running = true
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Metrics.spacing(12)

                ColumnLayout {

                    StyledText {
                        text: "Skip To Next Wallpaper"
                        font.pixelSize: Metrics.fontSize("normal")
                    }

                    StyledText {
                        text: "Skip to the next wallpaper in the directory."
                        font.pixelSize: Metrics.fontSize("small")
                    }
                }

                Item { Layout.fillWidth: true }

                StyledButton {
                    icon: "skip_next"
                    text: "Skip"
                    enabled: WallpaperSlideshow.wallpapers.length > 0

                    onClicked: {
                        Quickshell.execDetached([
                            "quickshell", "ipc","call","background","next"
                        ])
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Metrics.spacing(12)

                ColumnLayout {
                    Layout.fillWidth: true

                    StyledText {
                        text: "Change Interval"
                        font.pixelSize: Metrics.fontSize("normal")
                    }

                    StyledText {
                        text: "How often the wallpaper changes."
                        font.pixelSize: Metrics.fontSize("small")
                        color: Appearance.m3colors.m3onSurfaceVariant
                    }
                }

                StyledDropDown {
                    label: "Interval"
                    model: intervalOptions.map(opt => opt.label)
                    currentIndex: getIntervalIndex(Config.runtime.appearance.background.slideshow.interval)

                    onSelectedIndexChanged: (index) => {
                        Config.updateKey(
                            "appearance.background.slideshow.interval",
                            intervalOptions[index].value
                        )
                    }
                }
            }
        }
    }

    Process {
        id: folderPickerProc

        command: [
            "bash",
            Directories.scriptsPath + "/interface/selectfolder.sh",
            Config.runtime.appearance.background.slideshow.folder || Directories.pictures
        ]

        stdout: StdioCollector {
            onStreamFinished: {
                const out = text.trim()
                if (out !== "null" && out.length > 0)
                    Config.updateKey("appearance.background.slideshow.folder", out)
            }
        }
    }

    component Anim: NumberAnimation {
        duration: Metrics.chronoDuration(400)
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Appearance.animation.curves.standard
    }
}
