import QtQuick
import Quickshell.Widgets
import qs.config
import qs.darci.common
import qs.darci.services

// Workspaces: the number and, next to it, the icons of the apps that are open there.
// Left click: go there. Right click: map of all workspaces. Wheel: next or previous workspace.
Item {
    id: root

    property int activeId: 1
    property bool compact: false    // no room for all: only the current workspace and the ones with windows
    // width with every workspace shown, also while compact
    readonly property real fullWidth: {
        let sum = 6;
        for (let i = 0; i < repeater.count; i++)
            sum += repeater.itemAt(i)?.width ?? 0;
        return sum;
    }
    property bool open: false
    signal mapRequested

    readonly property var settings: Config.runtime.bar.modules.workspaces
    readonly property int highest: Math.max(activeId, ...Object.keys(Workspaces.byId).map(Number).filter(id => Workspaces.windows(id).length > 0))
    readonly property int count: Math.max(settings.workspaceIndicators, highest)

    implicitWidth: plate.width
    implicitHeight: Theme.barHeight

    Rectangle {
        id: plate
        anchors.verticalCenter: parent.verticalCenter
        width: cells.width + 6
        height: Theme.itemHeight
        radius: 8
        color: Theme.raise
        border.width: root.open ? 1 : 0
        border.color: Theme.water

        // Current workspace: slides and stretches to its cell
        Rectangle {
            readonly property Item target: { repeater.count; return repeater.itemAt(root.activeId - 1); }
            x: 3 + (target?.x ?? 0)
            y: 3
            width: target?.width ?? 0
            height: parent.height - 6
            radius: 6
            visible: target !== null
            color: Theme.raiseMore
            border.width: 1
            border.color: Qt.alpha(Theme.coral, 0.55)
            Behavior on x { NumberAnimation { duration: 220; easing.type: Easing.OutQuint } }
            Behavior on width { NumberAnimation { duration: 220; easing.type: Easing.OutQuint } }
        }

        Row {
            id: cells
            x: 3
            height: parent.height

            Repeater {
                id: repeater
                model: root.count

                Item {
                    id: cell

                    required property int index
                    readonly property int workspaceId: index + 1
                    readonly property bool active: workspaceId === root.activeId
                    readonly property bool urgent: Workspaces.byId[workspaceId]?.urgent ?? false
                    // One icon for each app, in the order the windows were opened
                    readonly property var apps: {
                        const ids = Workspaces.windows(workspaceId).map(w => w.wayland?.appId || w.lastIpcObject?.class || "").filter(id => id);
                        return [...new Set(ids)];
                    }
                    readonly property int shown: root.settings.showAppIcons ? Math.min(3, apps.length) : 0

                    visible: !root.compact || active || apps.length > 0
                    width: Math.max(Theme.bar(24), content.implicitWidth + Theme.bar(14))
                    height: parent.height
                    Behavior on width { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }

                    Row {
                        id: content
                        anchors.centerIn: parent
                        spacing: Theme.bar(5)

                        Numeral {
                            anchors.verticalCenter: parent.verticalCenter
                            text: cell.workspaceId
                            font.pixelSize: Theme.bar(12)
                            font.weight: cell.active ? Font.Bold : Font.Medium
                            color: cell.urgent ? Theme.amber : cell.active ? Theme.coral
                                : cell.apps.length > 0 || mouse.containsMouse ? Theme.text : Theme.faint
                            Behavior on color { ColorAnimation { duration: 150 } }
                        }

                        Repeater {
                            model: cell.apps.slice(0, cell.shown)

                            Item {
                                id: app
                                required property string modelData
                                readonly property string source: Apps.icon(modelData)
                                anchors.verticalCenter: parent.verticalCenter
                                width: Theme.bar(16)
                                height: Theme.bar(16)
                                opacity: cell.active || mouse.containsMouse ? 1 : 0.7
                                Behavior on opacity { NumberAnimation { duration: 150 } }

                                IconImage { anchors.fill: parent; visible: app.source !== ""; source: app.source }
                                // No icon known: first letter of the app
                                Rectangle {
                                    anchors.fill: parent
                                    visible: app.source === ""
                                    radius: 4
                                    color: Theme.raiseMore
                                    Numeral { anchors.centerIn: parent; text: app.modelData.slice(0, 1).toUpperCase(); font.pixelSize: Theme.bar(10) }
                                }
                            }
                        }

                        Numeral {
                            anchors.verticalCenter: parent.verticalCenter
                            visible: cell.shown > 0 && cell.apps.length > cell.shown
                            text: `+${cell.apps.length - cell.shown}`
                            font.pixelSize: Theme.bar(10)
                            color: Theme.dim
                        }
                    }

                    MouseArea {
                        id: mouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        onClicked: event => event.button === Qt.RightButton ? root.mapRequested() : Workspaces.go(`${cell.workspaceId}`)
                    }
                }
            }
        }
    }

    StepWheel { onStepped: direction => Workspaces.go(direction > 0 ? '"e-1"' : '"e+1"') }
}
