import QtQuick
import QtQuick.Layouts
import Quickshell.Services.UPower as Power
import qs.darci.common
import qs.darci.services

// How hard the machine works, and how hard it may (power profile; with a battery that is in BatteryPanel)
ColumnLayout {
    id: root

    readonly property int contentWidth: 336
    spacing: 0

    Segments {
        Layout.preferredWidth: root.contentWidth
        Layout.bottomMargin: 16
        visible: !Battery.present
        options: [
            { value: Power.PowerProfile.PowerSaver, name: "Saver", icon: "󰌪" },
            { value: Power.PowerProfile.Balanced, name: "Balanced", icon: "󰗑" },
            { value: Power.PowerProfile.Performance, name: "Perform", icon: "󰓅" }
        ].filter(o => o.value !== Power.PowerProfile.Performance || Power.PowerProfiles.hasPerformanceProfile)
        value: Power.PowerProfiles.profile
        onPicked: value => Power.PowerProfiles.profile = value
    }

    Item {
        Layout.preferredWidth: root.contentWidth
        implicitHeight: 18

        Row {
            spacing: 6
            Label { id: cpuLabel; text: "CPU"; color: Theme.dim }
            Numeral { anchors.baseline: cpuLabel.baseline; text: `${SysInfo.cpu}%`; color: Theme.coral }
            Numeral { anchors.baseline: cpuLabel.baseline; text: `${SysInfo.temperature}°C`; color: Theme.dim; visible: SysInfo.temperature > 0 }
        }
        Row {
            anchors.right: parent.right
            spacing: 6
            Label { id: ramLabel; text: "RAM"; color: Theme.dim }
            Numeral { anchors.baseline: ramLabel.baseline; text: `${SysInfo.memoryGi.toFixed(1)} of ${Math.round(SysInfo.memoryTotalGi)} GiB` }
        }
    }

    // The ground of the panel, so it runs out to the edges
    Ridge {
        Layout.topMargin: 6
        Layout.leftMargin: -Theme.panelPadding
        Layout.rightMargin: -Theme.panelPadding
        Layout.bottomMargin: -Theme.panelPadding
        implicitWidth: root.contentWidth + 2 * Theme.panelPadding
        implicitHeight: 60
    }
}
