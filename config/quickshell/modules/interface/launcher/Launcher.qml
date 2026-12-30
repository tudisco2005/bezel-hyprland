import QtQuick
import Quickshell
import Quickshell.Hyprland
import "../../../bezel/modules/shell" as Shell

// The bezel launcher (apps, calculator, commands, files, web, clipboard, wallpapers, shortcuts)
Scope {
    Shell.Launcher {
        screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
    }
}
