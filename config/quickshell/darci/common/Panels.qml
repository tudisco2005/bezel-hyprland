pragma Singleton

import QtQuick
import Quickshell
import qs.config

// Which bar panel is open, and on which monitor. Only one at a time.
// Icons on the right open their panel when the mouse rests on them (like the old bezel menus): a panel
// opened that way closes by itself when the mouse leaves, one opened with a click stays.
Singleton {
    id: root

    property string current: ""
    property string screenName: ""
    property var open: null            // the Drop of the last one
    // width of the one that is open on the right: the notifications move out of its way
    readonly property real rightWidth: current !== "" && open?.name === current && !open.hanging && open.side === Qt.AlignRight ? open.implicitWidth : 0
    property bool byHover: false
    property bool switching: false     // the open panel took the place of another one

    property string hoverItem: ""      // panel of the icon under the mouse
    property string hoverScreen: ""
    property bool hoverPanel: false    // mouse inside the open panel

    function toggle(name: string, screen: string): void {
        // a click on an icon whose panel opened by itself keeps the panel open
        if (current === name && screenName === screen && !byHover) {
            close();
        } else {
            byHover = false;
            show(name, screen);
        }
    }

    function show(name: string, screen: string): void {
        switching = current !== "" && screenName === screen;
        screenName = screen;
        current = name;
    }

    function close(): void {
        switching = false;
        current = "";
        byHover = false;
    }

    function enter(name: string, screen: string): void {
        if (!Config.runtime.bar.openOnHover)
            return;
        hoverItem = name;
        hoverScreen = screen;
        leaving.stop();
        resting.restart();
    }

    function leave(name: string): void {
        if (hoverItem !== name)
            return;
        hoverItem = "";
        resting.stop();
        leaving.restart();
    }

    onHoverPanelChanged: hoverPanel ? leaving.stop() : leaving.restart()

    Timer {
        id: resting
        interval: 180
        onTriggered: {
            if (!root.hoverItem || (root.current !== "" && !root.byHover) || root.current === root.hoverItem)
                return;
            root.byHover = true;
            root.show(root.hoverItem, root.hoverScreen);
        }
    }
    Timer {
        id: leaving
        interval: 350
        onTriggered: if (root.byHover && !root.hoverItem && !root.hoverPanel) root.close()
    }
}
