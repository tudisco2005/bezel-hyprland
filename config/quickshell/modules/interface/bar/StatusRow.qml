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

    height: Theme.barHeight

    // Opens a panel; `peek` also opens it on hover
    component PanelItem: BarItem {
        id: item
        property string name
        property bool peek: true
        padding: 6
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

    MediaItem {
        open: root.panel === "media"
        titleWidth: Math.max(0, Math.min(170, root.room - fixed.width - 80))
        onClicked: root.requested("media")
    }

    BarItem {
        visible: Store.stopwatchActive
        onClicked: Store.toggleStopwatch()
        onRightClicked: Store.resetStopwatch()
        Glyph { height: parent.height; text: Store.stopwatchRunning ? "󱎫" : "󰏤"; color: time.color }
        Stopwatch { id: time; height: parent.height; color: Store.stopwatchRunning ? Theme.water : Theme.dim }
    }

    Row {
        id: fixed
        height: parent.height

        PrivacyDots { visible: Nucleus.Privacy.any && root.icons.privacyDotsEnabled }

        // Background apps
        Row {
            height: parent.height
            spacing: 10
            leftPadding: 6
            rightPadding: 6
            visible: SystemTray.items.values.length > 0
            Repeater {
                model: SystemTray.items.values
                IconImage {
                    id: tray
                    required property SystemTrayItem modelData
                    anchors.verticalCenter: parent.verticalCenter
                    implicitSize: 16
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

        // Keeps the screen on while it is lit
        BarItem {
            padding: 6
            onClicked: Bezel.Caffeine.toggle()
            Glyph { height: parent.height; text: Bezel.Caffeine.active ? "󰅶" : "󰛊"; color: Bezel.Caffeine.active ? Theme.coral : Theme.dim }
        }

        // Right click: do not disturb. Rings when something comes in.
        PanelItem {
            name: "notifications"
            peek: false
            onRightClicked: Notifications.toggleDnd()

            Glyph {
                height: parent.height
                text: Notifications.dnd ? "󰂛" : "󰂚"
                color: Notifications.dnd ? Theme.faint : Theme.text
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
                height: parent.height
                visible: Notifications.count > 0
                text: Notifications.count
                color: Theme.coral
            }
        }

        PanelItem {
            name: "network"
            visible: root.icons.networkStatusEnabled
            Glyph { height: parent.height; text: Connectivity.icon; color: Connectivity.online ? Theme.text : Theme.faint }
            Glyph {
                height: parent.height
                visible: root.icons.bluetoothStatusEnabled && Connectivity.adapter !== null
                text: Connectivity.bluetoothIcon
                color: Connectivity.bluetoothOn ? Theme.text : Theme.faint
            }
        }

        PanelItem {
            name: "audio"
            onRightClicked: Audio.toggleMute()
            onScrolled: direction => Audio.step(direction)
            Glyph { height: parent.height; text: Audio.icon; color: Audio.muted ? Theme.faint : Theme.text }
            Glyph { height: parent.height; visible: Audio.micMuted; text: "󰍭"; color: Theme.faint }
        }

        // Processor and memory: a quiet icon, coloured and with the number when the machine is struggling
        PanelItem {
            id: system
            name: "system"
            readonly property color level: SysInfo.critical ? Theme.coral : SysInfo.warning ? Theme.amber : Theme.text
            Glyph { height: parent.height; text: "󰓅"; color: system.level }
            Numeral {
                height: parent.height
                visible: SysInfo.warning
                text: SysInfo.cpu > 70 ? `CPU ${SysInfo.cpu}%` : `RAM ${SysInfo.memory}%`
                color: system.level
            }
        }

        PanelItem {
            name: "battery"
            visible: Battery.present
            Numeral {
                height: parent.height
                text: Battery.percent
                color: Battery.critical ? Theme.coral : Battery.low ? Theme.amber : Theme.text
            }
            BatteryCell { anchors.verticalCenter: parent.verticalCenter }
        }

        // Weather right now, opens the forecast (same panel as the clock)
        PanelItem {
            name: "time"
            peek: false
            open: false     // the clock next to it lights up
            visible: Weather.now !== null
            spacing: 5
            Glyph {
                height: parent.height
                text: Weather.now ? Weather.icon(Weather.now.code, Weather.now.isDay) : ""
                font.pixelSize: 16
                color: Theme.water
            }
            Numeral { height: parent.height; text: Weather.now ? `${Math.round(Weather.now.temperature)}°` : "" }
        }

        // Date and time, opens calendar and weather
        PanelItem {
            name: "time"
            peek: false
            spacing: 8
            SystemClock { id: clock; precision: SystemClock.Minutes }
            Label {
                height: parent.height
                text: clock.date.toLocaleDateString(Theme.locale, "ddd d")
                font.capitalization: Font.Capitalize
                color: Theme.dim
            }
            Numeral {
                height: parent.height
                text: Qt.formatDateTime(clock.date, "HH:mm")
                font.pixelSize: 14
                font.weight: Font.Bold
                color: Theme.coral
            }
        }

        // Session, always the last one
        PanelItem {
            name: "power"
            Glyph { height: parent.height; text: "󰐥"; color: BezelConfig.Base.error }
        }
    }
}
