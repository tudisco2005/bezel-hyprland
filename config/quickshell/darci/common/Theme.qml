pragma Singleton

import QtQuick
import Quickshell
import qs.bezel.config as Bezel

// The darciarch elements with the bezel colours: near-black surfaces, one amber accent
// for "here, now, attention", cyan for levels and for what is on.
Singleton {
    readonly property int barHeight: Bezel.Base.barHeight
    readonly property int itemHeight: Math.max(20, barHeight - 10)
    readonly property int frame: Bezel.Theme.size.frame     // thickness of the frame around the screen
    readonly property int panelRadius: 14
    readonly property int panelPadding: 20
    readonly property int joinRadius: 12   // concave corner between bar, frame and panel

    readonly property string displayFont: Bezel.Theme.font.family   // numerals and headings
    readonly property string textFont: Bezel.Theme.font.family
    readonly property string iconFont: Bezel.Theme.font.icons

    // Names of days and months in the language of the system (LC_TIME)
    readonly property var locale: Bezel.Config.locale ? Qt.locale(Bezel.Config.locale) : Qt.locale()

    // Surfaces. Solid, so bar, frame and panels read as one piece
    readonly property color ink: Bezel.Base.background
    readonly property color tint: Bezel.Base.fgVariant
    readonly property color night: ink
    readonly property color whisper: Qt.alpha(tint, 0.05)
    readonly property color raise: Bezel.Base.container
    readonly property color raiseMore: Bezel.Base.containerHighest
    readonly property color hairline: Bezel.Base.outlineVariant

    // Text
    readonly property color text: Bezel.Base.fg
    readonly property color dim: Bezel.Base.fgVariant
    readonly property color faint: Qt.darker(Bezel.Base.outline, 1.25)

    // Meaning
    readonly property color coral: Bezel.Base.primary       // here, now, needs attention
    readonly property color peak: Qt.lighter(Bezel.Base.primary, 1.2)
    readonly property color water: Bezel.Base.secondary     // levels, on, flowing
    readonly property color amber: Bezel.Base.warning       // warning, light
    readonly property color violet: Bezel.Base.secondaryContainer
    readonly property color violetDark: Bezel.Base.containerHigh
}
