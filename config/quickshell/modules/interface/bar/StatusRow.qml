import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import Quickshell.Widgets
import qs.config
import qs.bezel.config as BezelConfig
import qs.bezel.services as Bezel
import qs.services as Nucleus
import qs.darci.bar
import qs.darci.common
import qs.darci.services

// Right side of the bar. Icons open the panel that belongs to them, on click or when the mouse rests on them.
Row {
    id: root

    required property var bar
    property string panel: ""
    property real room: 1000
    signal requested(string name)

    readonly property var icons: Config.runtime.bar.modules.statusIcons
    readonly property var show: Config.runtime.bar.modules.show
    readonly property int batteryReadings: BatteryHistory.samples.length   // records from login on, not from the first look at the panel

    height: Theme.barHeight

    // Opens a panel; `peek` also opens it on hover
    component PanelItem: BarItem {
        id: item
        property string name
        property bool peek: true
        padding: Theme.bar(6)
        open: root.panel === name
        onClicked: root.requested(name)
        onHoveredChanged: {
            if (!peek)
                return;
            if (hovered)
                Panels.enter(name, root.bar.screen.name);
            else
                Panels.leave(name);
        }
    }

    // As far from the icons as the app in front is from the workspaces on the other side
    readonly property int mediaGap: bar.width < 1400 ? 24 : 72

    MediaItem {
        id: media
        shown: root.show.media
        open: root.panel === "media"
        titleWidth: Math.max(0, Math.min(170, root.room - fixed.width - 80 - root.mediaGap))
        onClicked: root.requested("media")
    }
    // opens and closes together with it
    Item { width: root.mediaGap * media.width / Math.max(1, media.implicitWidth); height: 1; visible: media.visible }

    BarItem {
        visible: Store.stopwatchActive
        onClicked: Store.toggleStopwatch()
        onRightClicked: Store.resetStopwatch()
        Glyph { font.pixelSize: Theme.bar(15); height: parent.height; text: Store.stopwatchRunning ? "󱎫" : "󰏤"; color: time.color }
        Stopwatch { font.pixelSize: Theme.bar(13); id: time; height: parent.height; color: Store.stopwatchRunning ? Theme.water : Theme.dim }
    }

    // The timer, unless it is hidden in its panel (the eye). Click: pause, right click: off
    BarItem {
        visible: Countdown.active && Store.timerInBar
        onClicked: Countdown.toggle()
        onRightClicked: Countdown.reset()
        Glyph { font.pixelSize: Theme.bar(15); height: parent.height; text: Countdown.running ? "󰔛" : "󰏤"; color: Countdown.running ? Theme.amber : Theme.dim }
        Numeral { font.pixelSize: Theme.bar(13); height: parent.height; text: Format.clock(Countdown.seconds); color: Countdown.running ? Theme.amber : Theme.dim }
    }

    Row {
        id: fixed
        height: parent.height

        PrivacyDots { visible: Nucleus.Privacy.any && root.icons.privacyDotsEnabled }

        // Background apps
        Row {
            height: parent.height
            spacing: Theme.bar(10)
            leftPadding: Theme.bar(6)
            rightPadding: Theme.bar(6)
            visible: SystemTray.items.values.length > 0
            Repeater {
                model: SystemTray.items.values
                IconImage {
                    id: tray
                    required property SystemTrayItem modelData
                    anchors.verticalCenter: parent.verticalCenter
                    implicitSize: Theme.bar(16)
                    source: modelData.icon
                    MouseArea {
                        anchors.fill: parent
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        cursorShape: Qt.PointingHandCursor
                        onClicked: event => {
                            const item = tray.modelData;
                            if (event.button === Qt.LeftButton && !item.onlyMenu) {
                                item.activate();
                            } else if (item.hasMenu) {
                                const at = tray.mapToItem(null, 0, Theme.barHeight);
                                item.display(root.bar, at.x, at.y);
                            }
                        }
                    }
                }
            }
        }

        // Disk, processor, graphics card and memory, only while they are above their limit: a group of its own,
        // with a border around it
        Item {
            visible: Alerts.ids.length > 0
            width: alerts.width + 14
            height: parent.height

            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: alerts.width
                height: Theme.itemHeight
                radius: 8
                color: Theme.whisper
                border.width: 1
                border.color: Theme.mix(Theme.ink, Theme.tint, 0.38)
            }
            Row {
                id: alerts
                height: parent.height
                leftPadding: 3
                rightPadding: 3

                Repeater {
                    // by name, so that an icon stays the same one while its number changes
                    model: ScriptModel { values: Alerts.ids }
                    PanelItem {
                        id: alert
                        required property string modelData
                        readonly property var state: Alerts.find(modelData)
                        readonly property color tone: Theme.alarm(state?.value ?? 0, state?.limit ?? 0)
                        name: state?.panel ?? ""
                        open: name === "disk" && root.panel === "disk"
                        Glyph { height: parent.height; text: alert.state?.icon ?? ""; font.pixelSize: Theme.bar(14); color: alert.tone }
                        Numeral { height: parent.height; text: `${Math.floor(alert.state?.value ?? 0)}%`; font.pixelSize: Theme.bar(12); color: alert.tone }
                    }
                }
            }
        }

        // Keeps the screen on while it is lit
        BarItem {
            padding: Theme.bar(6)
            visible: root.show.caffeine || Bezel.Caffeine.active
            onClicked: Bezel.Caffeine.toggle()
            Glyph { font.pixelSize: Theme.bar(15); height: parent.height; text: Bezel.Caffeine.active ? "󰅶" : "󰛊"; color: Bezel.Caffeine.active ? Theme.coral : Theme.dim }
        }

        // Yellow while there is something that has not been read. Right click: do not disturb. Rings when something comes in.
        PanelItem {
            name: "notifications"
            peek: false
            onRightClicked: Notifications.toggleDnd()

            Glyph {
                font.pixelSize: Theme.bar(15)
                height: parent.height
                text: Notifications.dnd ? "󰂛" : "󰂚"
                color: Notifications.unread > 0 ? Theme.yellow : Notifications.dnd ? Theme.faint : Theme.text
                transformOrigin: Item.Top

                SequentialAnimation on rotation {
                    id: ring
                    running: false
                    NumberAnimation { to: 18; duration: 90; easing.type: Easing.OutQuad }
                    NumberAnimation { to: -15; duration: 140; easing.type: Easing.InOutQuad }
                    NumberAnimation { to: 10; duration: 120; easing.type: Easing.InOutQuad }
                    NumberAnimation { to: 0; duration: 120; easing.type: Easing.OutQuad }
                }
                Connections {
                    target: Notifications
                    function onArrived(): void {
                        if (!Notifications.dnd)
                            ring.restart();
                    }
                }
            }
            Numeral {
                font.pixelSize: Theme.bar(13)
                height: parent.height
                visible: Notifications.count > 0
                text: Notifications.count
                color: Notifications.unread > 0 ? Theme.yellow : Theme.dim
            }
        }

        // Language of the keyboard, only when there is more than one. Right click: the next one
        PanelItem {
            name: "keyboard"
            visible: KeyLayout.several && root.show.keyboard
            onRightClicked: KeyLayout.next()
            onScrolled: KeyLayout.next()
            Glyph { height: parent.height; text: "󰌌"; font.pixelSize: Theme.bar(15); color: Theme.dim }
            Numeral { height: parent.height; text: KeyLayout.code.toUpperCase(); font.pixelSize: Theme.bar(12) }
        }

        PanelItem {
            name: "network"
            visible: root.icons.networkStatusEnabled
            Glyph { font.pixelSize: Theme.bar(15); height: parent.height; text: Connectivity.icon; color: Connectivity.online ? Theme.text : Theme.faint }
            Glyph {
                font.pixelSize: Theme.bar(15)
                height: parent.height
                visible: root.icons.bluetoothStatusEnabled && Connectivity.adapter !== null
                text: Connectivity.bluetoothIcon
                color: Connectivity.bluetoothOn ? Theme.text : Theme.faint
            }
        }

        // Traffic: the arrow down is cyan while something comes in, the arrow up amber while something goes out
        PanelItem {
            name: "traffic"
            visible: root.show.traffic
            spacing: -1
            Glyph { height: parent.height; text: "󰁅"; font.pixelSize: Theme.bar(14); color: NetTraffic.downloading ? Theme.water : Theme.faint }
            Glyph { height: parent.height; text: "󰁝"; font.pixelSize: Theme.bar(14); color: NetTraffic.uploading ? Theme.peak : Theme.faint }
        }

        PanelItem {
            name: "audio"
            visible: root.show.audio
            onRightClicked: Audio.toggleMute()
            onScrolled: direction => Audio.step(direction)
            Glyph { font.pixelSize: Theme.bar(15); height: parent.height; text: Audio.icon; color: Audio.silent ? Theme.faint : Theme.text }
            Glyph { font.pixelSize: Theme.bar(15); height: parent.height; visible: Audio.micMuted; text: "󰍭"; color: Theme.faint }
        }

        // Temperature: the colour follows the part that is nearest to its limit, with the degrees when it gets hot
        PanelItem {
            name: "heat"
            visible: root.show.temperature
            readonly property color tone: Heat.hottest ? Theme.heat(Heat.level) : Theme.dim
            Glyph { font.pixelSize: Theme.bar(15); height: parent.height; text: Heat.level > 0.8 ? "󰸁" : "󰔏"; color: parent.parent.tone }
            Numeral { font.pixelSize: Theme.bar(13); height: parent.height; visible: Heat.level > 0.8; text: `${Math.round(Heat.hottest?.temp ?? 0)}°`; color: parent.parent.tone }
        }

        // Power: charge of every battery, and a plug while it is on the mains (full and without a number on a machine that has no battery).
        // The panel has the power profile, the time left and what is using the power
        PanelItem {
            name: "battery"
            visible: root.show.battery
            Glyph {
                height: parent.height
                visible: Battery.plugged || !Battery.present
                text: Battery.plugIcon
                font.pixelSize: Theme.bar(14)
                color: Theme.water
            }
            BatteryCell { anchors.verticalCenter: parent.verticalCenter; percent: Battery.present ? Battery.percent : 100 }
            Numeral {
                font.pixelSize: Theme.bar(13)
                height: parent.height
                visible: Battery.present && root.show.batteryPercent
                text: Battery.packs.length > 1 ? Battery.packs.map(p => `${Math.round(p.percentage * 100)}%`).join(" ") : `${Battery.percent}%`
                color: Battery.critical ? Theme.coral : Battery.low ? Theme.amber : Theme.text
            }
        }

        // Session, always the last one
        PanelItem {
            name: "power"
            Glyph { font.pixelSize: Theme.bar(15); height: parent.height; text: "󰐥"; color: BezelConfig.Base.error }
        }
    }
}
