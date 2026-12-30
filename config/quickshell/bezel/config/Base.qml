pragma Singleton
// The only link between the nucleus settings and the look of the shell: every colour used by the bar, the
// panels, the launcher and the lock screen comes from the nucleus colour scheme (MaterialColors), so changing
// scheme in the settings recolours everything. The login screen can't read your home: it ships greeter/Base.qml.
import QtQuick
import Quickshell
import qs.config as Nucleus

Singleton {
    readonly property var c: Nucleus.MaterialColors.colors
    readonly property color background: c.background            // bar, frame and panels: one solid piece
    readonly property color shade: c.surface_container_lowest
    readonly property color surface: c.surface
    readonly property color containerLow: c.surface_container_low
    readonly property color container: c.surface_container
    readonly property color containerHigh: c.surface_container_high
    readonly property color containerHighest: c.surface_container_highest
    readonly property color fg: c.on_surface
    readonly property color fgVariant: c.on_surface_variant
    readonly property color outline: c.outline
    readonly property color outlineVariant: c.outline_variant
    readonly property color primary: c.primary
    readonly property color fgPrimary: c.on_primary
    readonly property color primaryContainer: c.primary_container
    readonly property color fgPrimaryContainer: c.on_primary_container
    readonly property color secondary: c.secondary
    readonly property color secondaryContainer: c.secondary_container
    readonly property color fgSecondaryContainer: c.on_secondary_container
    readonly property color tertiary: c.tertiary
    readonly property color error: c.error
    readonly property color warning: "#ff9e64"

    readonly property int barHeight: Nucleus.Config.runtime.bar.density
}
