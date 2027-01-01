import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import qs.config
import qs.modules.components
import qs.services

ContentMenu {
    title: "Miscellaneous"
    description: "Configure misc settings."

    ContentCard {
        StyledText {
            text: "Mouse"
            font.pixelSize: Metrics.fontSize(20)
            font.bold: true
        }

        StyledSwitchOption {
            title: "Shake to find"
            description: "Shake the mouse and the cursor grows, until you stop."
            prefField: "misc.shakeToFind"
        }

        NumberStepper {
            visible: Config.runtime.misc.shakeToFind
            label: "How long to shake"
            description: "Seconds before the cursor grows. If it happens by mistake, raise it."
            prefField: "misc.shakeSeconds"
            minimum: 0.3
            maximum: 3
            step: 0.1
        }
    }

    ContentCard {
        StyledText {
            text: "Intelligence"
            font.pixelSize: Metrics.fontSize(20)
            font.bold: true
        }

        StyledSwitchOption {
            title: "Enabled"
            description: "Enable or disable intelligence."
            prefField: "misc.intelligence.enabled"
        }
    }

    ContentCard {
        StyledText {
            text: "Intelligence Bearer/API"
            font.pixelSize: Metrics.fontSize(20)
            font.bold: true
        }

        StyledTextField {
            id: apiKeyTextField

            clip: true
            horizontalAlignment: Text.AlignLeft
            placeholderText: Config.runtime.misc.intelligence.apiKey !== "" ? Config.runtime.misc.intelligence.apiKey : "Bearer Key"
            Layout.fillWidth: true

            Keys.onPressed: (event) => {
                if ((event.key === Qt.Key_S && (event.modifiers & Qt.ControlModifier)) ||
                    event.key === Qt.Key_Return ||
                    event.key === Qt.Key_Enter) {

                    event.accepted = true;
                    Config.updateKey("misc.intelligence.apiKey", apiKeyTextField.text);
                    Quickshell.execDetached(["notify-send", "Saved Bearer/API Key"])
                }
            }

            font.pixelSize: Metrics.fontSize(16)
        }

        Item {
            width: 20
        }

        InfoCard {
            title: "How to save the api key"
            description: "In order to save the api key press Enter/Return and it will save the api key to the config."
        }
    }
}