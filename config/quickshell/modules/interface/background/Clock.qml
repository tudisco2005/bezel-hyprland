import "../../components/morphedPolygons/geometry/offset.js" as Offset
import "../../components/morphedPolygons/material-shapes.js" as MaterialShapes // For polygons
import "../../components/morphedPolygons/shapes/corner-rounding.js" as CornerRounding
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.config
import qs.modules.components
import qs.modules.components.morphedPolygons
import qs.services

Scope {
    id: root

    property bool imageFailed: false

    // Same unlock-to-move flow as the desktop widget plugins:
    // right-click to unlock, drag anywhere, right-click again or press Done to lock.
    readonly property bool allowMove: Config.runtime.appearance.background.clock.rightClickToMove ?? true
    property bool moving: false

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: clock

            required property var modelData
            property int clockHeight: Config.runtime.appearance.background.clock.isAnalog ? 250 : 160
            property int clockWidth: Config.runtime.appearance.background.clock.isAnalog ? 250 : 360

            function clampPos(x, y) {
                const px = Number(x), py = Number(y);
                return {
                    x: Math.round(Math.max(0, Math.min(clock.width - clockWidth, isFinite(px) ? px : 0))),
                    y: Math.round(Math.max(0, Math.min(clock.height - clockHeight, isFinite(py) ? py : 0)))
                };
            }

            function savePosition() {
                const p = clampPos(rootContentContainer.x, rootContentContainer.y);
                Config.updateKey(["appearance", "background", "clock", "xPos"], p.x);
                Config.updateKey(["appearance", "background", "clock", "yPos"], p.y);
            }

            function resetPosition() {
                Config.updateKey(["appearance", "background", "clock", "xPos"], 0);
                Config.updateKey(["appearance", "background", "clock", "yPos"], 0);
            }

            function setRandomPosition() {
                const x = Math.floor(Math.random() * Math.max(0, width - clockWidth));
                const y = Math.floor(Math.random() * Math.max(0, height - clockHeight));
                animX.to = x;
                animY.to = y;
                moveAnim.start();
                Config.updateKey(["appearance", "background", "clock", "xPos"], x);
                Config.updateKey(["appearance", "background", "clock", "yPos"], y);
            }

            color: "transparent"
            visible: (Config.runtime.appearance.background.clock.enabled && Config.initialized && !root.imageFailed)
            exclusiveZone: 0
            WlrLayershell.layer: WlrLayer.Bottom
            screen: modelData
            // Full-screen input only while unlocked; otherwise accept input just on the clock
            // (or nothing at all when right-click-to-move is off).
            mask: root.moving ? null : (root.allowMove ? clockInput : noInput)

            Region {
                id: clockInput

                x: rootContentContainer.x
                y: rootContentContainer.y
                width: clockWidth
                height: clockHeight
            }

            Region {
                id: noInput
            }

            ParallelAnimation {
                id: moveAnim

                NumberAnimation {
                    id: animX

                    target: rootContentContainer
                    property: "x"
                    duration: Metrics.chronoDuration(400)
                    easing.type: Easing.InOutCubic
                }

                NumberAnimation {
                    id: animY

                    target: rootContentContainer
                    property: "y"
                    duration: Metrics.chronoDuration(400)
                    easing.type: Easing.InOutCubic
                }

            }

            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }

            Item {
                id: rootContentContainer

                height: clockHeight
                width: clockWidth
                Component.onCompleted: {
                    Qt.callLater(() => {
                        const p = clock.clampPos(
                            Config.runtime.appearance.background.clock.xPos,
                            Config.runtime.appearance.background.clock.yPos
                        );
                        x = p.x;
                        y = p.y;
                    });
                }

                Rectangle {
                    visible: root.moving
                    anchors.fill: parent
                    radius: Metrics.radius("large")
                    color: "transparent"
                    border.width: 2
                    border.color: Appearance.m3colors.m3primary
                    z: 100
                }

                MouseArea {
                    id: ma

                    anchors.fill: parent
                    enabled: root.allowMove || root.moving
                    acceptedButtons: root.moving ? (Qt.LeftButton | Qt.RightButton) : Qt.RightButton
                    cursorShape: root.moving ? Qt.SizeAllCursor : Qt.ArrowCursor
                    drag.target: root.moving ? rootContentContainer : null
                    drag.axis: Drag.XAndYAxis
                    drag.minimumX: 0
                    drag.maximumX: Math.max(0, clock.width - clockWidth)
                    drag.minimumY: 0
                    drag.maximumY: Math.max(0, clock.height - clockHeight)

                    onReleased: clock.savePosition()
                    onClicked: mouse => {
                        if (mouse.button === Qt.RightButton)
                            root.moving = !root.moving;
                    }
                }

                Item {
                    id: digitalClockContainer

                    visible: !Config.runtime.appearance.background.clock.isAnalog

                    Column {
                        spacing: Metrics.spacing(-40)

                        StyledText {
                            animate: false
                            text: Time.format("hh:mm")
                            font.pixelSize: Metrics.fontSize(Appearance.font.size.wildass * 3)
                            font.family: Metrics.fontFamily("main")
                            font.bold: true
                        }

                        StyledText {
                            anchors.left: parent.left
                            anchors.leftMargin: Metrics.margin(8)
                            animate: false
                            text: Time.format("dddd, dd/MM")
                            font.pixelSize: Metrics.fontSize(32)
                            font.family: Metrics.fontFamily("main")
                            font.bold: true
                        }

                    }

                }

                Item {
                    id: analogClockContainer

                    // the second hand is the only thing that needs a 1s tick
                    Demand {
                        target: Time
                        active: Config.runtime.appearance.background.clock.enabled
                            && Config.runtime.appearance.background.clock.isAnalog
                            && Config.runtime.appearance.background.clock.secondHand
                    }

                    property int hours: parseInt(Time.format("hh"))
                    property int minutes: parseInt(Time.format("mm"))
                    property int seconds: parseInt(Time.format("ss"))
                    readonly property real cx: width / 2
                    readonly property real cy: height / 2
                    property var shapes: [MaterialShapes.getCookie7Sided, MaterialShapes.getCookie9Sided, MaterialShapes.getCookie12Sided, MaterialShapes.getPixelCircle, MaterialShapes.getCircle, MaterialShapes.getGhostish]

                    anchors.fill: parent
                    visible: Config.runtime.appearance.background.clock.isAnalog
                    width: clock.width / 1.1
                    height: clock.height / 1.1

                    // Polygon
                    MorphedPolygon {
                        id: shapeCanvas

                        anchors.fill: parent
                        color: Appearance.m3colors.m3secondaryContainer
                        roundedPolygon: analogClockContainer.shapes[Config.runtime.appearance.background.clock.shape]()

                        transform: Rotation {
                            origin.x: shapeCanvas.width / 2
                            origin.y: shapeCanvas.height / 2
                            angle: shapeCanvas.rotation
                        }

                        NumberAnimation on rotation {
                            from: 0
                            to: 360
                            running: Config.runtime.appearance.animations.enabled && Config.runtime.appearance.background.clock.rotatePolygonBg
                            duration: Config.runtime.appearance.background.clock.rotationDuration * 1000
                            loops: Animation.Infinite
                        }
                    }

                    ClockDial {
                        id: dial
                        anchors.fill: parent
                        anchors.margins: parent.width * 0.12
                        color: Appearance.colors.colOnSecondaryContainer
                        z: 0
                    }

                    // Hour hand
                    StyledRect {
                        z: 2
                        width: 10
                        height: parent.height * 0.3
                        radius: Metrics.radius("full")
                        color: Qt.darker(Appearance.m3colors.m3secondary, 0.8)
                        x: analogClockContainer.cx - width / 2
                        y: analogClockContainer.cy - height
                        transformOrigin: Item.Bottom
                        rotation: (analogClockContainer.hours % 12 + analogClockContainer.minutes / 60) * 30
                    }

                    StyledRect {
                        anchors.centerIn: parent
                        width: 16
                        height: 16
                        radius: width / 2
                        color: Appearance.m3colors.m3secondary
                        z: 99 // Ensures its on top of everthing

                        // Inner dot
                        StyledRect {
                            width: parent.width / 2
                            height: parent.height / 2
                            radius: width / 2
                            anchors.centerIn: parent
                            z: 100
                            color: Appearance.m3colors.m3primaryContainer
                        }

                    }

                    // Minute hand
                    StyledRect {
                        width: 18
                        height: parent.height * 0.35
                        radius: Metrics.radius("full")
                        color: Appearance.m3colors.m3secondary
                        x: analogClockContainer.cx - width / 2
                        y: analogClockContainer.cy - height
                        transformOrigin: Item.Bottom
                        rotation: analogClockContainer.minutes * 6
                        z: 10 // On top of all hands
                    }

                    // Second hand
                    StyledRect {
                        visible: Config.runtime.appearance.background.clock.secondHand
                        width: 4
                        height: parent.height * 0.28
                        radius: Metrics.radius("full")
                        color: Appearance.m3colors.m3error
                        x: analogClockContainer.cx - width / 2
                        y: analogClockContainer.cy - height
                        transformOrigin: Item.Bottom
                        rotation: analogClockContainer.seconds * 6
                        z: 2
                    }

                    StyledText {
                        text: Time.format("hh")
                        anchors.top: parent.top 
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.topMargin: Metrics.margin(30)
                        font.pixelSize: Metrics.fontSize(80)
                        font.bold: true
                        opacity: 0.3
                        animate: false
                    }

                    StyledText {
                        text: Time.format("mm")
                        anchors.top: parent.top 
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.topMargin: Metrics.margin(110)
                        font.pixelSize: Metrics.fontSize(80)
                        font.bold: true
                        opacity: 0.3
                        animate: false
                    }

                    IpcHandler {
                        function changePosition() {
                            clock.setRandomPosition();
                        }
                        function move() { root.moving = !root.moving }
                        function resetPosition() { clock.resetPosition() }

                        target: "clock"
                    }

                }

            }

            // shown only while moving: hint + Done, follows the clock
            Rectangle {
                id: moveBar

                visible: root.moving
                width: barRow.implicitWidth + 24
                height: 40
                radius: 20
                x: Math.max(0, Math.min(rootContentContainer.x, clock.width - width))
                y: (rootContentContainer.y + clockHeight + 10 + height < clock.height)
                    ? rootContentContainer.y + clockHeight + 10
                    : Math.max(0, rootContentContainer.y - height - 10)
                color: Appearance.m3colors.m3secondaryContainer
                border.width: 1
                border.color: Appearance.m3colors.m3outlineVariant

                RowLayout {
                    id: barRow
                    anchors.centerIn: parent
                    spacing: 10

                    MaterialSymbol {
                        icon: "open_with"
                        iconSize: 18
                        color: Appearance.m3colors.m3onSurface
                    }
                    StyledText {
                        animate: false
                        text: "Drag to move"
                        font.pixelSize: Metrics.fontSize(13)
                        color: Appearance.m3colors.m3onSurface
                    }
                    Rectangle {
                        implicitWidth: doneText.implicitWidth + 20
                        implicitHeight: 28
                        radius: 14
                        color: doneArea.containsMouse ? Appearance.m3colors.m3primary : Appearance.m3colors.m3surfaceContainer

                        StyledText {
                            id: doneText
                            anchors.centerIn: parent
                            animate: false
                            text: "Done"
                            font.pixelSize: Metrics.fontSize(13)
                            color: doneArea.containsMouse ? Appearance.m3colors.m3onPrimary : Appearance.m3colors.m3onSurface
                        }
                        MouseArea {
                            id: doneArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.moving = false
                        }
                    }
                }
            }

        }

    }

}
