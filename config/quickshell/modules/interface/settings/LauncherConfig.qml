import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.config
import qs.modules.components

// Options of the launcher (bezel/modules/shell/Launcher.qml, SUPER+Space)
ContentMenu {
    title: "Launcher"
    description: "Apps, clipboard, wallpapers and shortcuts: SUPER+Space."

    ContentCard {
        StyledText { text: "Look"; font.pixelSize: Metrics.fontSize(20); font.bold: true }
        NumberStepper {
            label: "Size"
            description: "Percent. Text, icons and rows follow it."
            prefField: "launcher.size"
            minimum: 70
            maximum: 160
            step: 5
        }
        NumberStepper {
            label: "Distance from the top"
            description: "Percent of the height of the screen."
            prefField: "launcher.fromTop"
            minimum: 5
            maximum: 50
            step: 5
        }
        NumberStepper {
            label: "Rows"
            description: "How many are visible before the list scrolls."
            prefField: "launcher.rows"
            minimum: 3
            maximum: 12
            step: 1
        }
        NumberStepper {
            label: "Rows of wallpapers"
            description: "Four in each row."
            prefField: "launcher.wallpaperRows"
            minimum: 1
            maximum: 4
            step: 1
        }
        StyledSwitchOption {
            title: "Descriptions"
            description: "What each app is, next to its name."
            prefField: "launcher.showDescriptions"
        }
        StyledSwitchOption {
            title: "Keys at the bottom"
            description: "Reminder of the keys and number of results."
            prefField: "launcher.showHints"
        }
        StyledButton {
            text: "Try it"
            icon: "search"
            onClicked: Quickshell.execDetached(["quickshell", "ipc", "call", "shell", "launcher", "apps"])
        }
    }
    ContentCard {
        StyledText { text: "Search"; font.pixelSize: Metrics.fontSize(20); font.bold: true }
        StyledSwitchOption {
            title: "Most used first"
            description: "Apps you open often and recently come first. Off: in order of name."
            prefField: "launcher.sortByUse"
        }
        StyledSwitchOption {
            title: "Web search below the apps"
            description: "Last row, for what you typed. With ? in front it always works."
            prefField: "launcher.showWebRow"
        }
        StyledText { text: "Search engine"; font.pixelSize: Metrics.fontSize(16) }
        RowLayout {
            spacing: Metrics.spacing(8)
            Repeater {
                model: [
                    { label: "Google", value: "google" },
                    { label: "DuckDuckGo", value: "duckduckgo" },
                    { label: "Bing", value: "bing" },
                    { label: "Startpage", value: "startpage" },
                    { label: "Ecosia", value: "ecosia" }
                ]
                StyledButton {
                    required property var modelData
                    text: modelData.label
                    checked: Config.runtime.launcher.webSearchEngine === modelData.value
                    onClicked: Config.updateKey("launcher.webSearchEngine", modelData.value)
                }
            }
        }
    }
    ContentCard {
        StyledText { text: "Clipboard"; font.pixelSize: Metrics.fontSize(20); font.bold: true }
        StyledSwitchOption {
            title: "Small pictures"
            description: "Shows the images you copied next to their name."
            prefField: "launcher.clipboardImages"
        }
    }
}
