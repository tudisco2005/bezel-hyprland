import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import qs.darci.common
import qs.darci.services

// Network traffic: how much, over the last minutes, and which programs make it right now
ColumnLayout {
    id: root

    readonly property int contentWidth: 410
    readonly property int rows: 6
    readonly property int rateWidth: 78
    readonly property int pidWidth: 62

    spacing: 0

    Component.onCompleted: NetTraffic.wanted = true
    Component.onDestruction: NetTraffic.wanted = false

    TrafficChart {
        Layout.preferredWidth: root.contentWidth
        icon: "󰁅"
        title: "Download"
        tint: Theme.water
        rate: NetTraffic.down
        history: NetTraffic.downHistory
    }
    TrafficChart {
        Layout.preferredWidth: root.contentWidth
        Layout.topMargin: 12
        icon: "󰁝"
        title: "Upload"
        tint: Theme.peak
        rate: NetTraffic.up
        history: NetTraffic.upHistory
        timeLabels: true
    }

    component Cell: Numeral {
        width: root.rateWidth
        height: parent.height
        horizontalAlignment: Text.AlignRight
        font.pixelSize: 12
    }

    Item {
        Layout.fillWidth: true
        Layout.topMargin: 16
        implicitHeight: 22
        Label { height: parent.height; text: "Programs using it now"; color: Theme.dim }
        Row {
            anchors.right: parent.right
            height: parent.height
            Cell { width: root.pidWidth; text: "PID"; color: Theme.dim }
            Cell { text: "󰁅"; font.family: Theme.iconFont; font.pixelSize: 14; color: Theme.water }
            Cell { text: "󰁝"; font.family: Theme.iconFont; font.pixelSize: 14; color: Theme.peak }
        }
    }

    // Always as tall: programs come and go every second
    Item {
        Layout.fillWidth: true
        Layout.topMargin: 2
        implicitHeight: root.rows * 28

        Label {
            anchors.centerIn: parent
            width: parent.width - 40
            visible: NetTraffic.apps.length === 0
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.Wrap
            text: NetTraffic.available ? "Nothing at the moment" : "The list needs the nettraffic component: run ./install.sh again and choose it"
            color: Theme.dim
        }

        ListView {
            id: list
            anchors.fill: parent
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            interactive: count > root.rows
            model: NetTraffic.apps

            delegate: Item {
                id: row
                required property var modelData
                readonly property string iconPath: Apps.icon(modelData.name)
                readonly property bool quiet: modelData.down + modelData.up < 1

                width: list.width
                height: 28

                IconImage {
                    id: icon
                    visible: row.iconPath !== ""
                    anchors.verticalCenter: parent.verticalCenter
                    implicitSize: 16
                    source: row.iconPath
                }
                Glyph { visible: !icon.visible; width: 16; height: parent.height; text: "󰆍"; color: Theme.dim }
                Label {
                    x: 26
                    height: parent.height
                    width: parent.width - 26 - 2 * root.rateWidth - root.pidWidth - 4
                    elide: Text.ElideRight
                    text: row.modelData.name || "Unknown"
                    color: row.quiet ? Theme.dim : Theme.text
                }
                Row {
                    anchors.right: parent.right
                    height: parent.height
                    Cell { width: root.pidWidth; text: row.modelData.pid || "–"; font.weight: Font.Normal; color: Theme.dim }
                    Cell { text: Format.rate(row.modelData.down); color: row.modelData.down < 1000 ? Theme.dim : Theme.text }
                    Cell { text: Format.rate(row.modelData.up); color: row.modelData.up < 1000 ? Theme.dim : Theme.text }
                }
            }
        }
    }

    Label {
        Layout.topMargin: 10
        text: `Since startup: ${Format.size(NetTraffic.totalDown)} down, ${Format.size(NetTraffic.totalUp)} up`
        color: Theme.dim
        font.pixelSize: 12
        font.weight: Font.Normal
    }
}
