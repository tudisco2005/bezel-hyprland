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
    readonly property real energy: device.energy                // Wh, all batteries together
    readonly property real capacity: device.energyCapacity      // Wh when full, today
    // what is left of the capacity it had when new, 0 if the battery does not tell
    readonly property real health: {
        const known = packs.filter(p => p.healthSupported && p.healthPercentage > 0);
        return known.length ? known.reduce((sum, p) => sum + p.healthPercentage, 0) / known.length : 0;
    }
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
