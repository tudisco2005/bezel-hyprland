import QtQuick
import QtQuick.Layouts
import qs.config
import qs.modules.components

// Options of the bar at the top (modules/interface/bar)
ContentMenu {
    title: "Bar"
    description: "The bar at the top of the screen."

    ContentCard {
        StyledText { text: "Bar"; font.pixelSize: Metrics.fontSize(20); font.bold: true }
        StyledSwitchOption {
            title: "Open panels on hover"
            description: "Panels on the right open when the mouse rests on their icon. A click always works."
            prefField: "bar.openOnHover"
        }
        NumberStepper {
            label: "Height"
            description: "Height of the bar in pixels."
            prefField: "bar.density"
            minimum: 30
            maximum: 48
            step: 2
        }
    }
    ContentCard {
        StyledText { text: "Workspaces"; font.pixelSize: Metrics.fontSize(20); font.bold: true }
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
    }
}
