import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import qs.config
import qs.modules.components
import qs.services

Item {
    id: root

    Layout.fillWidth: true
    Layout.fillHeight: true

    property int logoOffset: -30

    Column {
        anchors.centerIn: parent
        width: 460
        spacing: Metrics.spacing(14)

        Item {
            width: parent.width
            height: Metrics.fontSize(200)

            StyledText {
                text: SystemDetails.osIcon
                anchors.centerIn: parent
                x: root.logoOffset
                font.pixelSize: Metrics.fontSize(200)
            }
        }

        StyledText {
            text: "Nucleus Shell"
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            font.family: "Outfit ExtraBold"
            font.pixelSize: Metrics.fontSize(26)
        }

        StyledText {
            text: "nucleus-shell base · bezel look, launcher and lock screen · darciarch panels"
            width: parent.width
            wrapMode: Text.Wrap
            horizontalAlignment: Text.AlignHCenter
            font.pixelSize: Metrics.fontSize(14)
            color: Appearance.m3colors.m3onSurfaceVariant
        }

        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: Metrics.spacing(12)

            StyledButton {
                text: "View on GitHub"
                icon: "code"
                secondary: true
                onClicked: Qt.openUrlExternally("https://github.com/xZepyx/nucleus-shell")
            }

            StyledButton {
                text: "Report Issue"
                icon: "bug_report"
                secondary: true
                onClicked: Qt.openUrlExternally("https://github.com/xZepyx/nucleus-shell/issues")
            }
        }
    }

    StyledText {
        text: "bezel-nucleus, based on nucleus-shell " + Config.runtime.shell.version
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: Metrics.margin(24)
        font.pixelSize: Metrics.fontSize(12)
        color: Appearance.m3colors.m3onSurfaceVariant
    }
}
