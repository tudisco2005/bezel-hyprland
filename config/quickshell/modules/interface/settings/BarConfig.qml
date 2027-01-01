import QtQuick
import QtQuick.Layouts
import qs.config
import qs.darci.common as Darci
import qs.modules.components

// Options of the bar at the top (modules/interface/bar)
ContentMenu {
    title: "Bar"
    description: "The bar at the top of the screen."

    ContentCard {
        StyledText { text: "Bar"; font.pixelSize: Metrics.fontSize(20); font.bold: true }
        RowLayout {
            spacing: Metrics.spacing(16)
            ColumnLayout {
                Layout.fillWidth: true
                StyledText { Layout.fillWidth: true; text: "Open the panels with"; font.pixelSize: Metrics.fontSize(16); wrapMode: Text.Wrap }
                StyledText {
                    Layout.fillWidth: true
                    text: Config.runtime.bar.openOnHover ? "The mouse resting on an icon opens its panel. A click keeps it open." : "A click on an icon opens its panel, and another one closes it."
                    font.pixelSize: Metrics.fontSize(12)
                    wrapMode: Text.Wrap
                }
            }
            Darci.Segments {
                implicitWidth: 180
                implicitHeight: 36
                options: [{ value: true, name: "Hover" }, { value: false, name: "Click" }]
                value: Config.runtime.bar.openOnHover
                onPicked: value => Config.updateKey("bar.openOnHover", value)
            }
        }
        NumberStepper {
            label: "Height"
            description: "Height of the bar in pixels. Icons and text follow it."
            prefField: "bar.density"
            minimum: 30
            maximum: 48
            step: 2
        }
    }
    ContentCard {
        StyledText { text: "Weather and clock"; font.pixelSize: Metrics.fontSize(20); font.bold: true }
        WeatherPlace { Layout.fillWidth: true }
        StyledSwitchOption {
            title: "Weather"
            description: "Icon and temperature next to the time."
            prefField: "bar.modules.show.weather"
        }
        StyledSwitchOption {
            title: "Date"
            description: "Day and month next to the time."
            prefField: "bar.modules.show.date"
        }
        StyledSwitchOption {
            title: "Seconds"
            description: "Redraws the clock every second."
            prefField: "bar.modules.show.seconds"
        }
    }
    ContentCard {
        StyledText { text: "Workspaces"; font.pixelSize: Metrics.fontSize(20); font.bold: true }
        StyledSwitchOption {
            title: "App name"
            description: "Name of the app in front, before the workspaces."
            prefField: "bar.modules.show.appName"
        }
        StyledSwitchOption {
            title: "App icons"
            description: "Show the icons of the open apps in their workspace."
            prefField: "bar.modules.workspaces.showAppIcons"
        }
        NumberStepper {
            label: "Workspaces"
            description: "Workspaces that are always shown. Higher ones appear while they have windows."
            prefField: "bar.modules.workspaces.workspaceIndicators"
            minimum: 1
            maximum: 10
            step: 1
        }
    }
    ContentCard {
        StyledText { text: "Status icons"; font.pixelSize: Metrics.fontSize(20); font.bold: true }
        StyledSwitchOption {
            title: "Network"
            description: "Wi-Fi or cable."
            prefField: "bar.modules.statusIcons.networkStatusEnabled"
        }
        StyledSwitchOption {
            title: "Bluetooth"
            description: "Shown only when there is an adapter."
            prefField: "bar.modules.statusIcons.bluetoothStatusEnabled"
        }
        StyledSwitchOption {
            title: "Privacy dots"
            description: "Coloured dots while an app uses microphone, camera, location or shares the screen."
            prefField: "bar.modules.statusIcons.privacyDotsEnabled"
        }
        StyledSwitchOption {
            title: "Music"
            description: "Title of what is playing."
            prefField: "bar.modules.show.media"
        }
        StyledSwitchOption {
            title: "Coffee cup"
            description: "Keeps the screen on. Always shown while it is lit."
            prefField: "bar.modules.show.caffeine"
        }
        StyledSwitchOption {
            title: "Keyboard language"
            description: "Shown only with more than one (kb_layout in hyprland.lua)."
            prefField: "bar.modules.show.keyboard"
        }
        StyledSwitchOption {
            title: "Traffic"
            description: "Arrows that light up while something goes in or out."
            prefField: "bar.modules.show.traffic"
        }
        StyledSwitchOption {
            title: "Volume"
            description: "Volume, devices and mixer."
            prefField: "bar.modules.show.audio"
        }
        StyledSwitchOption {
            title: "Temperature"
            description: "Coloured by the hottest part."
            prefField: "bar.modules.show.temperature"
        }
        StyledSwitchOption {
            title: "Battery"
            description: "Charge and power profile."
            prefField: "bar.modules.show.battery"
        }
        StyledSwitchOption {
            title: "Battery percentage"
            description: "The number next to the battery."
            prefField: "bar.modules.show.batteryPercent"
        }
    }
    ContentCard {
        StyledText { text: "Alerts"; font.pixelSize: Metrics.fontSize(20); font.bold: true }
        StyledText {
            Layout.fillWidth: true
            wrapMode: Text.Wrap
            text: "Percent from which each one appears in the bar, yellow and then redder. 100: never."
            font.pixelSize: Metrics.fontSize(12)
            opacity: 0.7
        }
        NumberStepper {
            label: "Disk"
            description: "Space used, on internal disks and USB sticks."
            prefField: "bar.alerts.disk"
            minimum: 50
            maximum: 100
            step: 5
        }
        NumberStepper {
            label: "Memory"
            description: "RAM in use."
            prefField: "bar.alerts.memory"
            minimum: 50
            maximum: 100
            step: 5
        }
        NumberStepper {
            label: "CPU"
            description: "Average of the last 6 seconds."
            prefField: "bar.alerts.cpu"
            minimum: 50
            maximum: 100
            step: 5
        }
        NumberStepper {
            label: "GPU"
            description: "Checked every 10 seconds, where the graphics card tells."
            prefField: "bar.alerts.gpu"
            minimum: 50
            maximum: 100
            step: 5
        }
    }
}
