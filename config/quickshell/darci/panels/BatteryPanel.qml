import QtQuick
import QtQuick.Layouts
import Quickshell.Services.UPower as Power
import qs.darci.bar
import qs.darci.common
import qs.darci.services

// Everything about power: battery, power profile, brightness, and what is using it right now
ColumnLayout {
    id: root

    readonly property int contentWidth: 356
    readonly property color level: Battery.critical ? Theme.coral : Battery.low ? Theme.amber : Theme.good
    readonly property real watts: PowerStats.batteryWatts ?? Battery.watts

    property var asked                  // power profile that was just picked
    property bool refused: false

    spacing: 0

    Component.onCompleted: PowerStats.wanted = true
    Component.onDestruction: PowerStats.wanted = false

    // "48°C · 6.2 W", without what the machine does not tell
    function details(temperature: var, watts: var): string {
        return [temperature > 0 ? `${Math.round(temperature)}°C` : "", watts !== null && watts >= 0 ? `${watts.toFixed(watts < 10 ? 1 : 0)} W` : ""]
            .filter(s => s).join(" · ");
    }

    // ---- Battery
    Label {
        text: Battery.present ? "Battery" : "Power"
        font.pixelSize: 16
        font.weight: Font.Bold
    }
    Numeral {
        Layout.topMargin: 6
        text: Battery.present ? `${Battery.percent}%` : "Mains"
        font.pixelSize: 40
        color: root.level
    }
    Label {
        Layout.topMargin: 2
        text: !Battery.present ? "No battery in this machine"
            : Battery.full ? "Fully charged"
            : Battery.charging ? (Battery.secondsLeft > 0 ? `Charging, full in ${Format.duration(Battery.secondsLeft)}` : "Charging")
            : Battery.plugged ? "Plugged in, not charging"
            : Battery.secondsLeft > 0 ? `${Format.duration(Battery.secondsLeft)} left` : "On battery"
    }

    Rectangle {
        Layout.fillWidth: true
        Layout.topMargin: 16
        visible: Battery.present
        implicitHeight: 8
        radius: 4
        color: Theme.raiseMore
        Rectangle {
            width: Math.max(height, parent.width * Battery.percent / 100)
            height: parent.height
            radius: 4
            color: root.level
            Behavior on width { NumberAnimation { duration: 300 } }
        }
    }

    component Fact: Column {
        property string figure
        property string name
        Layout.fillWidth: true
        Layout.preferredWidth: 1
        spacing: 3
        Numeral { anchors.horizontalCenter: parent.horizontalCenter; text: parent.figure; font.pixelSize: 15; font.weight: Font.Bold }
        Label { anchors.horizontalCenter: parent.horizontalCenter; text: parent.name; color: Theme.dim; font.pixelSize: 12 }
    }
    RowLayout {
        Layout.preferredWidth: root.contentWidth
        Layout.topMargin: 14
        visible: Battery.present
        spacing: 0
        Fact { figure: `${root.watts.toFixed(1)} W`; name: Battery.charging ? "charging" : "draw" }
        Fact { Layout.preferredWidth: 1.6; figure: `${Battery.energy.toFixed(1)} / ${Math.round(Battery.capacity)} Wh`; name: "energy" }
        Fact { visible: Battery.health > 0; figure: `${Math.round(Battery.health)}%`; name: "health" }
    }

    // Laptops with two of them
    Row {
        Layout.topMargin: 12
        visible: Battery.packs.length > 1
        spacing: 16
        Repeater {
            model: Battery.packs
            Row {
                required property var modelData
                required property int index
                spacing: 7
                Label { id: packName; text: `Battery ${index + 1}`; color: Theme.dim }
                BatteryCell { anchors.verticalCenter: packName.verticalCenter; percent: Math.round(modelData.percentage * 100) }
                Numeral { anchors.baseline: packName.baseline; text: `${Math.round(modelData.percentage * 100)}%` }
            }
        }
    }

    // ---- Power profile
    Label {
        Layout.topMargin: 18
        text: "POWER PROFILE"
        color: Theme.dim
        font.pixelSize: 11
        font.letterSpacing: 2
    }
    component Profile: MouseArea {
        id: option
        property var profile
        property string name
        property string icon
        readonly property bool chosen: Power.PowerProfiles.profile === profile
        readonly property color ink: !enabled ? Theme.faint : chosen || containsMouse ? Theme.text : Theme.dim

        Layout.fillWidth: true
        Layout.preferredWidth: 1
        implicitHeight: 62
        hoverEnabled: true
        onClicked: {
            root.refused = false;
            root.asked = profile;
            Power.PowerProfiles.profile = profile;
            answer.restart();
        }

        Rectangle {
            anchors.fill: parent
            radius: 11
            color: option.chosen ? Theme.raiseMore : Theme.raise
            border.width: option.chosen ? 1 : 0
            border.color: Theme.dim
        }
        Column {
            anchors.centerIn: parent
            spacing: 6
            Glyph { anchors.horizontalCenter: parent.horizontalCenter; text: option.icon; font.pixelSize: 19; color: option.ink }
            Label { anchors.horizontalCenter: parent.horizontalCenter; text: option.name; font.pixelSize: 12; color: option.ink }
        }
    }
    RowLayout {
        Layout.preferredWidth: root.contentWidth
        Layout.topMargin: 10
        spacing: 8
        Profile { profile: Power.PowerProfile.PowerSaver; name: "Saver"; icon: "󰌪" }
        Profile { profile: Power.PowerProfile.Balanced; name: "Balanced"; icon: "󰗑" }
        Profile { profile: Power.PowerProfile.Performance; name: "Performance"; icon: "󰓅"; enabled: Power.PowerProfiles.hasPerformanceProfile }
    }
    // The machine has the last word: some laptops refuse the fastest profile on battery
    Timer { id: answer; interval: 1500; onTriggered: root.refused = Power.PowerProfiles.profile !== root.asked }
    Label {
        visible: text !== ""
        Layout.preferredWidth: root.contentWidth
        Layout.topMargin: 8
        wrapMode: Text.Wrap
        font.pixelSize: 12
        color: root.refused ? Theme.coral : Theme.dim
        text: root.refused ? "The machine refused this profile" + (Battery.plugged ? "" : ": try again plugged in")
            : !Power.PowerProfiles.hasPerformanceProfile ? "Performance is not available on this machine"
            : Power.PowerProfiles.degradationReason === Power.PerformanceDegradationReason.HighTemperature ? "Performance is held back: too hot"
            : Power.PowerProfiles.degradationReason === Power.PerformanceDegradationReason.LapDetected ? "Performance is held back: the laptop is on a lap"
            : ""
    }

    BatteryChart {
        Layout.fillWidth: true
        Layout.topMargin: 16
        visible: Battery.present
    }

    LevelSlider {
        Layout.fillWidth: true
        Layout.topMargin: 10
        visible: Brightness.device !== ""
        icon: "󰃠"
        tint: Theme.amber
        percent: Brightness.percent
        onMoved: value => Brightness.set(value)
        onStepped: direction => Brightness.step(direction)
    }
    Label {
        visible: Brightness.device === ""
        Layout.topMargin: 10
        text: "󰃠  This screen has no adjustable brightness"
        color: Theme.dim
        font.pixelSize: 12
    }

    // ---- What is using it
    component Load: Column {
        id: load
        property string name
        property string figure
        property string note
        property real percent: 0
        property color tint: Theme.water

        Layout.fillWidth: true
        Layout.preferredWidth: 1     // all as wide as each other
        Layout.alignment: Qt.AlignTop
        spacing: 3

        Ring {
            anchors.horizontalCenter: parent.horizontalCenter
            implicitWidth: 62
            implicitHeight: 62
            thickness: 4
            tint: load.percent > 90 ? Theme.coral : load.tint
            value: load.percent / 100
            Numeral { anchors.centerIn: parent; text: load.figure }
        }
        Label { anchors.horizontalCenter: parent.horizontalCenter; topPadding: 3; text: load.name; color: Theme.dim; font.pixelSize: 12 }
        Label {
            anchors.horizontalCenter: parent.horizontalCenter
            text: load.note
            color: Theme.dim
            font.pixelSize: 11
            font.weight: Font.Normal
        }
    }

    RowLayout {
        Layout.preferredWidth: root.contentWidth
        Layout.topMargin: 18
        spacing: 4

        Load {
            name: "CPU"
            figure: `${SysInfo.cpu}%`
            percent: SysInfo.cpu
            tint: Theme.peak
            note: root.details(SysInfo.temperature, PowerStats.cpuWatts)
        }
        // Laptops often have two: the one in the processor, and a bigger one that sleeps most of the time
        Repeater {
            model: PowerStats.gpus
            Load {
                required property var modelData
                name: modelData.name === "GPU" || PowerStats.gpus.length < 2 ? "GPU" : `GPU ${modelData.name}`
                figure: modelData.asleep ? "off" : modelData.busy === null ? "–" : `${Math.round(modelData.busy)}%`
                percent: modelData.busy ?? 0
                note: root.details(modelData.temperature, modelData.watts)
            }
        }
        Load {
            name: "RAM"
            figure: `${SysInfo.memory}%`
            percent: SysInfo.memory
            tint: Theme.dim
            note: `${SysInfo.memoryGi.toFixed(1)} of ${Math.round(SysInfo.memoryTotalGi)} GiB`
        }
    }

    component Flow: Row {
        property string icon
        property var rates
        property var signs: ["↓", "↑"]
        spacing: 7
        Glyph { id: flowIcon; text: parent.icon; color: Theme.dim }
        Numeral {
            anchors.verticalCenter: flowIcon.verticalCenter
            text: `${parent.signs[0]} ${Format.rate(parent.rates[0])}  ${parent.signs[1]} ${Format.rate(parent.rates[1])}`
            font.pixelSize: 11
            font.weight: Font.Normal
            color: Theme.dim
        }
    }
    Item {
        Layout.preferredWidth: root.contentWidth
        Layout.topMargin: 14
        implicitHeight: 18
        Flow { icon: "󰋊"; rates: PowerStats.disk; signs: ["read", "write"] }
        Flow { anchors.right: parent.right; icon: "󰛳"; rates: PowerStats.net }
    }

    // CPU and memory over the last minute and a half, the ground of the panel: it runs out to the edges
    Ridge {
        Layout.topMargin: 8
        Layout.leftMargin: -Theme.panelPadding
        Layout.rightMargin: -Theme.panelPadding
        Layout.bottomMargin: -Theme.panelPadding
        implicitWidth: root.contentWidth + 2 * Theme.panelPadding
        implicitHeight: 52
    }
}
