import QtQuick
import Quickshell

// One bar (with its panels and the frame around the screen) per monitor
Scope {
    Variants {
        model: Quickshell.screens
        TopBar {}
    }
}
