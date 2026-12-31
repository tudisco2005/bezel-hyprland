import QtQuick
import QtQuick.Layouts
import qs.darci.common
import qs.darci.services

// Temperatures: the main parts, the fans and their speed, and every sensor of the machine
ColumnLayout {
    id: root

    readonly property int contentWidth: 380
    readonly property var parts: ({
        cpu: { name: "Processor", short: "CPU", icon: "󰻠" },
        gpu: { name: "Graphics", short: "GPU", icon: "󰢮" },
        memory: { name: "Memory", short: "RAM", icon: "󰍛" },
        drive: { name: "Drives", short: "Drive", icon: "󰋊" },
        network: { name: "Network", short: "Net", icon: "󰀂" },
        battery: { name: "Battery", short: "Battery", icon: "󰁹" },
        board: { name: "Board and other", short: "Board", icon: "󰚗" }
    })
    readonly property var order: Object.keys(parts)
    // Every sensor, part by part
    readonly property var list: order.reduce((all, part) => all.concat(Heat.sensors.filter(s => s.part === part)), [])

    spacing: 0

    Component.onCompleted: Heat.wanted = true
    Component.onDestruction: Heat.wanted = false

    Label {
        visible: Heat.sensors.length === 0
        Layout.preferredWidth: root.contentWidth
        horizontalAlignment: Text.AlignHCenter
        topPadding: 12
        bottomPadding: 12
        wrapMode: Text.Wrap
        text: "This machine does not report any temperature. Virtual machines never do."
        color: Theme.dim
    }

    // ---- The main parts, each with its hottest sensor
    RowLayout {
        visible: Heat.sensors.length > 0
        Layout.preferredWidth: root.contentWidth
        spacing: 4
        Repeater {
            model: ["cpu", "gpu", "memory", "drive"].filter(p => Heat.sensors.some(s => s.part === p))
            Column {
                id: part
                required property string modelData
                readonly property var sensor: Heat.part(modelData)
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                spacing: 6
                Ring {
                    anchors.horizontalCenter: parent.horizontalCenter
                    implicitWidth: 70
                    implicitHeight: 70
                    thickness: 5
                    value: part.sensor ? Heat.heat(part.sensor) : 0
                    tint: Theme.heat(part.sensor ? Heat.heat(part.sensor) : 0)
                    Numeral { anchors.centerIn: parent; text: part.sensor ? `${Math.round(part.sensor.temp)}°` : ""; font.pixelSize: 18 }
                }
                Label { anchors.horizontalCenter: parent.horizontalCenter; text: root.parts[part.modelData].short; color: Theme.dim; font.pixelSize: 12 }
            }
        }
    }

    // ---- Fans
    Item {
        visible: Heat.fans.length > 0
        Layout.fillWidth: true
        Layout.topMargin: 18
        implicitHeight: 20
        Label { height: parent.height; text: "Fans"; color: Theme.dim }
        Row {
            anchors.right: parent.right
            height: parent.height
            spacing: 14
            Repeater {
                model: Heat.fans
                Row {
                    required property var modelData
                    height: 20
                    spacing: 6
                    Label { height: parent.height; text: modelData.name; color: Theme.dim; font.pixelSize: 12 }
                    Numeral { height: parent.height; text: modelData.rpm > 0 ? `${modelData.rpm} rpm` : "still"; font.pixelSize: 12 }
                }
            }
        }
    }
    Segments {
        visible: Heat.answered
        Layout.fillWidth: true
        Layout.topMargin: 8
        options: [
            { value: "auto", name: "Auto", icon: "󰈐" },
            { value: "manual", name: "Manual", icon: "󰒓" },
            { value: "max", name: "Max", icon: "󰓅" }
        ]
        value: Heat.mode
        onPicked: value => Heat.setMode(value)
    }

    component Speed: RowLayout {
        id: speed
        property string name
        property int percent
        signal moved(real percent)
        visible: Heat.answered && Heat.mode === "manual"
        Layout.fillWidth: true
        spacing: 4
        Label { Layout.preferredWidth: 30; text: speed.name; color: Theme.dim }
        LevelSlider {
            Layout.fillWidth: true
            icon: "󰈐"
            percent: speed.percent
            onMoved: value => speed.moved(value * 100)
            onStepped: direction => speed.moved(speed.percent + 5 * direction)
        }
    }
    Speed { Layout.topMargin: 8; name: "CPU"; percent: Heat.cpuSpeed; onMoved: percent => Heat.setSpeed("cpu", percent) }
    Speed { name: "GPU"; percent: Heat.gpuSpeed; onMoved: percent => Heat.setSpeed("gpu", percent) }

    Label {
        visible: text !== ""
        Layout.preferredWidth: root.contentWidth
        Layout.topMargin: 8
        wrapMode: Text.Wrap
        font.pixelSize: 12
        color: Heat.guard || Heat.failed ? Theme.coral : Theme.dim
        text: Heat.guard ? "Too hot: full speed until it cools down"
            : Heat.answered && Heat.failed ? "The laptop refused this speed: back to automatic"
            : Heat.control && !Heat.answered ? "To set the speed, run ./install.sh again and choose the acer component"
            : Heat.answered && Heat.mode === "manual" ? `From ${Heat.lowest}%. Above 92°C the fans go to full speed anyway. Back to automatic at every start.`
            : ""
    }

    // ---- Every sensor
    ListView {
        id: list
        Layout.preferredWidth: root.contentWidth
        Layout.topMargin: 16
        visible: count > 0
        implicitHeight: Math.min(contentHeight, 400)
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        model: root.list.length     // the rows stay where they are while the values change
        delegate: Column {
            id: row
            required property int index
            readonly property var sensor: root.list[index] ?? { part: "board", device: "", name: "", temp: 0, limit: 100 }
            readonly property bool first: index === 0 || root.list[index - 1]?.part !== sensor.part
            readonly property string title: sensor.part !== "drive" ? sensor.name || sensor.device
                : [sensor.device, sensor.name === "Composite" ? "" : sensor.name].filter(s => s).join(", ")
            width: list.width

            Row {
                visible: row.first
                height: row.index === 0 ? 24 : 34
                spacing: 8
                Glyph { height: 24; anchors.bottom: parent.bottom; text: root.parts[row.sensor.part].icon; color: Theme.dim; font.pixelSize: 14 }
                Label { height: 24; anchors.bottom: parent.bottom; text: root.parts[row.sensor.part].name; color: Theme.dim }
            }
            Item {
                width: parent.width
                height: 24
                Label { x: 23; height: parent.height; width: 176; elide: Text.ElideRight; text: row.title; font.pixelSize: 12 }
                Rectangle {
                    x: 210
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - 210 - 52
                    height: 4
                    radius: 2
                    color: Theme.raiseMore
                    Rectangle {
                        width: Math.max(4, parent.width * Math.min(1, Heat.heat(row.sensor)))
                        height: 4
                        radius: 2
                        color: Theme.heat(Heat.heat(row.sensor))
                        Behavior on width { NumberAnimation { duration: 350; easing.type: Easing.OutQuint } }
                    }
                }
                Numeral { anchors.right: parent.right; anchors.rightMargin: 6; height: parent.height; text: `${Math.round(row.sensor.temp)}°C`; font.pixelSize: 12 }
            }
        }
    }
}
