pragma Singleton
// Theme: the single place for colors, fonts, sizes and animations.
// To change the look, change this file.
import QtQuick
import Quickshell

Singleton {
    // ---- colours: all from Base.qml. Two sets of names because the modules use both ----
    readonly property QtObject c: QtObject {
        readonly property color ink:    Qt.alpha(Base.surface, 0.88)
        readonly property color pill:   Qt.alpha(Base.containerHigh, 0.70)
        readonly property color ink0:   Base.background
        readonly property color ink1:   Base.containerLow
        readonly property color ink4:   Base.containerHighest
        readonly property color ink5:   Base.outlineVariant
        readonly property color fg:     Base.fg
        readonly property color fg2:    Base.fgVariant
        readonly property color muted:  Base.outline
        readonly property color dim:    Qt.darker(Base.outline, 1.7)
        readonly property color blue:   Base.primary
        readonly property color violet: Base.secondary
        readonly property color aqua:   Base.secondary
        readonly property color warm:   Base.primary
        readonly property color green:  Base.tertiary
        readonly property color orange: Base.warning
        readonly property color red:    Base.error
        readonly property color frame:  Base.surface
        readonly property color panel:  Base.surface
        readonly property color cell:   Base.container
        readonly property color shade:  Base.shade
    }
    readonly property QtObject m: QtObject {
        readonly property color surface:      Base.surface
        readonly property color container:    Base.container
        readonly property color containerHigh: Base.containerHigh
        readonly property color containerHighest: Base.containerHighest
        readonly property color fg:    Base.fg
        readonly property color fgVariant: Base.fgVariant
        readonly property color outline:      Base.outline
        readonly property color outlineVariant: Base.outlineVariant
        readonly property color primary:      Base.primary      // the one accent: active workspace, clock
        readonly property color fgPrimary:    Base.fgPrimary
        readonly property color primaryContainer: Base.primaryContainer
        readonly property color fgPrimaryContainer: Base.fgPrimaryContainer
        readonly property color secondaryContainer: Base.secondaryContainer
        readonly property color fgSecondaryContainer: Base.fgSecondaryContainer
        readonly property color tertiary:     Base.tertiary
        readonly property color error:        Base.error
        readonly property color warning:      Base.warning
        readonly property color barGroup:     Base.container
        readonly property color barGlass:     Base.background   // bar, frame and panels: solid, they read as one piece
        readonly property color glass:        Qt.alpha(Base.surface, 0.50)
    }

    // ---- fonts ----
    readonly property QtObject font: QtObject {
        readonly property string family: "JetBrainsMono Nerd Font"
        readonly property string icons: "JetBrainsMono Nerd Font Propo"
        readonly property string symbols: "Material Symbols Rounded" // icons by ligature name, FILL axis = state
        readonly property int small:  13
        readonly property int normal: 15
        readonly property int large:  17
    }

    // ---- sizes ----
    readonly property QtObject size: QtObject {
        readonly property int barHeight: Base.barHeight   // horizontal bar at the top
        readonly property int barMargin: 8      // distance from the screen edge
        readonly property int sideMargin: 10
        readonly property int radius: 12        // groups
        readonly property int pillHeight: 24
        readonly property int spacing: 6
        readonly property int frame: 8          // frame thickness at the bottom (0 = no frame; keep it even: scale 1.5)
        readonly property int frameSide: 4      // the same, left and right
        readonly property bool hasFrame: frame > 0
        readonly property int frameRadius: 11   // inner frame corners (they round the outer window corners)
        readonly property int barWidth: frame     // left edge: just the frame (the bar is at the top)
        readonly property int fillet: 12        // concave fillets of panels coming out of the edges (even)
        readonly property int islandHeight: 26
        // edge panels
        readonly property int sheetWidth: 1120
        readonly property int topHeight: 150     // same as the bottom one: symmetric panels
        readonly property int bottomHeight: 150
        readonly property int sheetPad: 14
        readonly property int sheetGap: 10
        readonly property int sheetRadius: 22
        readonly property int cellRadius: 12
        readonly property int eventHeight: 38
        // width of n columns of the 12-column grid (same top and bottom: cells line up)
        function span(n) {
            const col = (sheetWidth - 2 * sheetPad - 11 * sheetGap) / 12;
            return n * col + (n - 1) * sheetGap;
        }
    }

    // ---- animations ----
    readonly property QtObject anim: QtObject {
        readonly property int fast: 150
        readonly property int normal: 250
        readonly property int slow: 450
    }
}
