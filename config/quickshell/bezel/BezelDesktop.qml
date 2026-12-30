import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.bezel.services
import "modules/shell"

// The rest of the bezel desktop: widgets on the wallpaper, peek (SUPER), overview (SUPER+Tab),
// screenshots (Print) and the password prompt for admin rights.
Scope {
    id: root
    readonly property var focused: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]

    Variants {
        model: Quickshell.screens
        DesktopLayer { required property var modelData; screen: modelData }
    }
    LazyLoader { active: Ui.shown === "overview"; Overview { screen: root.focused } }
    LazyLoader { active: Ui.shown === "peek"; Peek { screen: root.focused } }
    LazyLoader { active: Shot.active; Screenshot { screen: root.focused } }
    LazyLoader { active: Polkit.active; PolkitDialog { screen: root.focused } }
}
