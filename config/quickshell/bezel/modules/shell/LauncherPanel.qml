// Launcher panel ("Spotlight" style): one search line with mode tabs, results below, key hints at the bottom.
// Lives inside Launcher.qml (window, open/close and logic); split out so it can be rendered in dev-harness.qml.
// Height follows the content: just the search line when there is nothing to show.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import qs.bezel.config
import qs.bezel.services
import qs.bezel.components
import qs.darci.services as DarciServices

Item {
    id: root
    required property var win
    // every size in here is given for 1 and grows with this
    readonly property real zoom: Math.max(50, Config.launcher.size) / 100
    function s(size: real): int { return Math.round(size * zoom); }
    readonly property int rowH: s(46)
    readonly property int maxRows: Math.max(1, Config.launcher.rows)
    readonly property int imageH: 2 * rowH      // pictures in the clipboard history
    readonly property int wallRows: Math.max(1, Math.min(Config.launcher.wallpaperRows, Math.ceil(win.wallIdx.length / 4)))
    function rowHeight(r: var): int { return r.image ? imageH : rowH; }
    readonly property bool grid: win.kind === "wallpapers"
    readonly property int count: grid ? win.wallIdx.length : win.results.length
    readonly property int bodyH: grid ? wallRows * s(112) + 2 * s(6)
                               : count === 0 ? (win.query !== "" || win.mode !== "apps" ? s(52) : 0)
                               : Math.min(win.results.slice(0, maxRows).reduce((sum, r) => sum + rowHeight(r), 0), maxRows * rowH) + 2 * s(6)

    width: s(640)
    implicitHeight: col.implicitHeight

    // the window clears the search when the mode changes or the launcher opens
    Connections {
        target: root.win
        function onModeChanged() { input.text = ""; }
        function onOpenChanged() { if (root.win.open) { input.text = ""; input.forceActiveFocus(); } }
    }
    Connections {
        target: Ui
        function onLauncherType(text) { input.text = text; input.cursorPosition = text.length; }
    }

    RRect {
        anchors.fill: parent
        radius: Theme.size.radius; antialiasing: true
        color: Theme.c.frame
        border.width: 1; border.color: Theme.m.outlineVariant
    }

    Column {
        id: col
        width: parent.width

        // ---------- search line ----------
        Item {
            width: parent.width; height: root.s(58)
            // shell-like prompt: ❯ search · = calc · $ command · / files · ? web
            Txt {
                id: prompt
                x: root.s(20); anchors.verticalCenter: parent.verticalCenter
                text: ({ calc: "=", cmd: "$", files: "/", web: "?" })[win.kind] ?? "❯"
                color: Theme.m.primary; font.pixelSize: root.s(22); font.bold: true
            }
            TextInput {
                id: input
                anchors { left: prompt.right; leftMargin: root.s(14); right: tabs.left; rightMargin: root.s(14); verticalCenter: parent.verticalCenter }
                color: Theme.m.fg
                font.family: Theme.font.family; font.pixelSize: root.s(19)
                selectionColor: Theme.m.primary; selectedTextColor: Theme.m.fgPrimary
                focus: win.open
                clip: true
                onTextChanged: win.query = text
                Txt {
                    visible: input.text === ""
                    color: Theme.m.outline; font.pixelSize: root.s(19)
                    text: ({ apps: "Search apps", clipboard: "Search clipboard", wallpapers: "Search wallpapers", keys: "Search shortcuts" })[win.mode]
                }
                Keys.onPressed: event => {
                    const shift = event.modifiers & Qt.ShiftModifier;
                    if (event.key === Qt.Key_Escape) Ui.close();
                    else if (event.key === Qt.Key_Down) win.move(root.grid ? 4 : 1);
                    else if (event.key === Qt.Key_Up) win.move(root.grid ? -4 : -1);
                    else if (root.grid && event.key === Qt.Key_Right) win.move(1);
                    else if (root.grid && event.key === Qt.Key_Left) win.move(-1);
                    else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) win.activate(root.grid ? win.wallIdx[win.current] : win.current, shift);
                    else if (event.key === Qt.Key_Tab || event.key === Qt.Key_Backtab) {
                        const i = win.modes.findIndex(m => m[0] === win.mode);
                        Ui.launcherMode = win.modes[(i + (event.key === Qt.Key_Backtab ? win.modes.length - 1 : 1)) % win.modes.length][0];
                    }
                    else if (event.key === Qt.Key_Delete && shift && win.kind === "clipboard") win.forget(win.current);
                    else return;
                    event.accepted = true;
                }
            }
            // modes as text tabs (Tab cycles); the active one has an amber underline
            Row {
                id: tabs
                anchors { right: parent.right; rightMargin: root.s(16); verticalCenter: parent.verticalCenter }
                spacing: root.s(14)
                Repeater {
                    model: win.modes
                    Item {
                        id: tab
                        required property var modelData
                        readonly property bool on: win.mode === modelData[0] && win.kind === win.mode
                        width: tl.implicitWidth; height: root.s(26)
                        Txt {
                            id: tl
                            anchors.centerIn: parent
                            text: ({ apps: "apps", clipboard: "clip", wallpapers: "walls", keys: "keys" })[tab.modelData[0]]
                            font.pixelSize: root.s(Theme.font.small); font.bold: tab.on
                            color: tab.on ? Theme.m.primary : tabArea.containsMouse ? Theme.m.fg : Theme.m.outline
                        }
                        Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 2; color: Theme.m.primary; visible: tab.on }
                        MouseArea { id: tabArea; anchors.fill: parent; anchors.margins: -4; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { Ui.launcherMode = tab.modelData[0]; input.forceActiveFocus(); } }
                    }
                }
            }
        }

        Rectangle { visible: root.bodyH > 0; width: parent.width; height: 1; color: Theme.m.outlineVariant }

        // ---------- results ----------
        Item {
            width: parent.width; height: root.bodyH
            visible: height > 0

            ListView {
                id: list
                visible: !root.grid
                anchors { fill: parent; margins: root.s(6) }
                clip: true
                model: win.results
                currentIndex: win.current
                highlightMoveDuration: 0
                boundsBehavior: Flickable.StopAtBounds
                // delegates use plain Rectangles: with the software renderer the view's clip does not
                // apply to Shape-based RRects, which would be drawn outside the list while scrolling
                delegate: Rectangle {
                    id: row
                    required property var modelData
                    required property int index
                    readonly property bool sel: index === win.current
                    width: list.width; height: root.rowHeight(modelData); radius: root.s(6)
                    color: sel ? Theme.m.secondaryContainer : rowArea.containsMouse ? Theme.m.container : "transparent"
                    // selected: amber bar on the left, like a cursor line
                    Rectangle { visible: row.sel; x: 0; width: 3; height: parent.height - 16; anchors.verticalCenter: parent.verticalCenter; color: Theme.m.primary }
                    Item {
                        id: ico
                        readonly property string thumb: row.modelData.image ? Clip.thumb(row.modelData.image) : ""
                        x: root.s(12); width: row.modelData.image ? root.s(132) : root.s(28); height: row.modelData.image ? row.height - root.s(12) : root.s(28); anchors.verticalCenter: parent.verticalCenter
                        IconImage { anchors.fill: parent; source: row.modelData.icon ?? ""; visible: !!row.modelData.icon; asynchronous: true }
                        // a picture that was copied, in small
                        Image {
                            id: small
                            anchors.fill: parent
                            visible: status === Image.Ready
                            source: ico.thumb
                            fillMode: Image.PreserveAspectFit
                            horizontalAlignment: Image.AlignLeft
                            sourceSize: Qt.size(ico.width * 2, ico.height * 2)
                            asynchronous: true
                        }
                        MIcon { anchors.centerIn: parent; visible: !row.modelData.icon && !small.visible; text: row.modelData.sym ?? ""; filled: row.sel; color: row.sel ? Theme.m.primary : Theme.m.fgVariant; font.pixelSize: root.s(22) }
                    }
                    Txt {
                        id: ttl
                        anchors { left: ico.right; leftMargin: root.s(12); verticalCenter: parent.verticalCenter }
                        width: Math.min(implicitWidth, parent.width - ico.width - root.s(140))
                        text: row.modelData.title; elide: Text.ElideRight
                        font.pixelSize: root.s(Theme.font.small) + 2; font.bold: row.sel
                        color: row.sel ? Theme.m.fgSecondaryContainer : Theme.m.fg
                    }
                    // subtitle on the same line, dimmer (Spotlight-like)
                    Txt {
                        anchors { left: ttl.right; leftMargin: root.s(10); right: what.visible ? what.left : hint.left; rightMargin: root.s(10); verticalCenter: parent.verticalCenter }
                        visible: Config.launcher.showDescriptions || win.kind !== "apps"
                        text: row.modelData.sub; elide: Text.ElideRight
                        color: Theme.m.outline; font.pixelSize: root.s(Theme.font.small)
                    }
                    // the picture is on the left, what it is on the right
                    MIcon {
                        id: what
                        visible: small.visible
                        anchors { right: bin.left; rightMargin: root.s(28); verticalCenter: parent.verticalCenter }
                        text: "image"; filled: row.sel
                        color: row.sel ? Theme.m.primary : Theme.m.fgVariant; font.pixelSize: root.s(22)
                    }
                    Txt { id: hint; anchors { right: bin.left; rightMargin: bin.width > 0 ? root.s(4) : root.s(14); verticalCenter: parent.verticalCenter } text: row.sel ? "↵" : ""; color: Theme.m.primary }
                    MouseArea {
                        id: rowArea
                        anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: win.activate(row.index, false)
                    }
                    // clipboard: delete this one
                    MouseArea {
                        id: bin
                        readonly property bool there: win.kind === "clipboard"
                        anchors { right: parent.right; rightMargin: there ? root.s(6) : 0; verticalCenter: parent.verticalCenter }
                        width: there ? root.s(38) : 0; height: parent.height      // as tall as the row: a near miss must not copy it
                        visible: there
                        opacity: row.sel || rowArea.containsMouse || containsMouse ? 1 : 0
                        hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: win.forget(row.index)
                        Rectangle { anchors.centerIn: parent; width: root.s(34); height: width; radius: root.s(6); color: Theme.m.container; visible: bin.containsMouse }
                        MIcon { anchors.centerIn: parent; text: "delete"; color: bin.containsMouse ? Theme.m.error : Theme.m.fgVariant; font.pixelSize: root.s(20) }
                    }
                }
                Txt {
                    anchors.centerIn: parent
                    visible: win.results.length === 0
                    text: win.mode === "clipboard" && win.query === "" ? "clipboard is empty" : "no results"
                    color: Theme.m.outline
                }
            }

            // wallpaper grid
            GridView {
                id: gridView
                visible: root.grid
                anchors { fill: parent; margins: root.s(6) }
                clip: true
                cellWidth: width / 4; cellHeight: root.s(112)
                model: root.grid ? win.wallIdx : []
                currentIndex: win.current
                boundsBehavior: Flickable.StopAtBounds
                delegate: Item {
                    id: cellW
                    required property int modelData
                    required property int index
                    readonly property bool sel: index === win.current
                    width: gridView.cellWidth; height: gridView.cellHeight
                    Rectangle {
                        anchors { fill: parent; margins: 4 }
                        radius: 4
                        color: Theme.m.container
                        border.width: cellW.sel ? 2 : 0; border.color: Theme.m.primary
                        Image {
                            anchors { fill: parent; margins: cellW.sel ? 4 : 0 }
                            source: win.walls ? DarciServices.LiveWallpaper.preview(String(win.walls.get(cellW.modelData, "fileUrl"))) : ""
                            sourceSize.width: root.s(260); sourceSize.height: root.s(160)
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                        }
                        // it moves, or changes with the hour
                        Rectangle {
                            id: badge
                            readonly property string file: win.walls?.get(cellW.modelData, "fileName") ?? ""
                            readonly property bool day: DarciServices.LiveWallpaper.isDay(file)
                            visible: day || DarciServices.LiveWallpaper.isVideo(file)
                            anchors { right: parent.right; bottom: parent.bottom; margins: root.s(8) }
                            width: root.s(22); height: root.s(22); radius: root.s(11)
                            color: Qt.rgba(0, 0, 0, 0.65)
                            Text { anchors.centerIn: parent; text: badge.day ? "󰖙" : "󰐊"; font.family: Theme.font.icons; font.pixelSize: root.s(13); color: Theme.m.primary }
                        }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: win.activate(cellW.modelData, false) }
                    }
                }
            }
        }

        // ---------- key hints ----------
        Rectangle { visible: root.bodyH > 0 && Config.launcher.showHints; width: parent.width; height: 1; color: Theme.m.outlineVariant }
        Item {
            visible: root.bodyH > 0 && Config.launcher.showHints
            width: parent.width; height: root.s(30)
            Txt {
                x: root.s(16); anchors.verticalCenter: parent.verticalCenter
                text: win.mode === "clipboard" ? "↵ copy   ⇧del remove   tab mode   esc close"
                    : win.kind === "cmd" ? "↵ run   ⇧↵ in terminal   esc close"
                    : win.kind === "files" ? "↵ open   ⇧↵ open folder   esc close"
                    : "↵ open   = calc   > command   / files   ? web   tab mode   esc close"
                color: Theme.m.outline; font.pixelSize: root.s(11)
            }
            // the whole clipboard history, with a second click to be sure
            Txt {
                id: clearAll
                property bool sure: false
                visible: win.kind === "clipboard" && Clip.items.length > 0
                anchors { right: total.left; rightMargin: root.s(16); verticalCenter: parent.verticalCenter }
                text: sure ? "click again to delete everything" : "delete all"
                color: sure || clearMouse.containsMouse ? Theme.m.error : Theme.m.outline; font.pixelSize: root.s(11)
                onVisibleChanged: sure = false
                Timer { interval: 3000; running: clearAll.sure; onTriggered: clearAll.sure = false }
                MouseArea {
                    id: clearMouse
                    anchors.fill: parent; anchors.margins: -root.s(6)
                    hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (clearAll.sure) Clip.clear();
                        clearAll.sure = !clearAll.sure;
                    }
                }
            }
            Txt {
                id: total
                anchors { right: parent.right; rightMargin: root.s(16); verticalCenter: parent.verticalCenter }
                text: root.count + (root.count === 1 ? " result" : " results")
                color: Theme.m.outline; font.pixelSize: root.s(11)
            }
        }
    }
}
