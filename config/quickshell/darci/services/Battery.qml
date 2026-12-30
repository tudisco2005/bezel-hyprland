pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.UPower

Singleton {
    id: root

    readonly property var device: UPower.displayDevice
    readonly property bool present: device.isLaptopBattery
    readonly property int percent: Math.round(device.percentage * 100)
    readonly property bool plugged: !UPower.onBattery
    readonly property bool charging: device.state === UPowerDeviceState.Charging
    readonly property bool full: device.state === UPowerDeviceState.FullyCharged
    readonly property bool critical: device.ready && UPower.onBattery && percent <= 15
    readonly property bool low: device.ready && UPower.onBattery && percent <= 20

    // Each battery on its own, for laptops with more than one
    readonly property var packs: UPower.devices.values.filter(d => d.isLaptopBattery && d.isPresent)
    readonly property real watts: Math.abs(device.changeRate)
    // UPower needs a while for its estimate after the plug is pulled: until then, energy left over power draw
    readonly property real secondsLeft: charging ? device.timeToFull
        : plugged ? 0
        : device.timeToEmpty > 0 ? device.timeToEmpty
        : watts >= 0.5 ? device.energy / watts * 3600 : 0
    readonly property string plugIcon: charging ? "󱐋" : "󰚥"

    onCriticalChanged: if (critical)
        Quickshell.execDetached(["notify-send", "-u", "critical", "-a", "Battery", "-i", "battery-caution",
            "Battery critical", "You need to charge"])
}
