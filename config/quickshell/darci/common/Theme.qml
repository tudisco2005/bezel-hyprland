pragma Singleton

import QtQuick
import Quickshell
import qs.bezel.config as Bezel

// The darciarch elements with the bezel colours: near-black surfaces, one amber accent
// for "here, now, attention", cyan for levels and for what is on.
Singleton {
    readonly property int barHeight: Bezel.Base.barHeight
    readonly property int itemHeight: Math.max(20, barHeight - 10)
    // sizes inside the bar are given for a height of 36 and follow the real one
    function bar(size: real): int {
        return Math.round(size * barHeight / 36);
    }
    readonly property int frame: Bezel.Theme.size.frame     // thickness of the frame around the screen, at the bottom
    readonly property int frameSide: Bezel.Theme.size.frameSide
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
    readonly property color danger: Bezel.Base.error
    readonly property color good: "#8cf48c"                 // a battery that is fine
    readonly property color yellow: "#f2d14b"               // the amber of the theme is too near to the red

    function mix(a: color, b: color, t: real): color {
        return Qt.rgba(a.r + (b.r - a.r) * t, a.g + (b.g - a.g) * t, a.b + (b.b - a.b) * t, 1);
    }

    // Colour of something that is above its limit, in percent: yellow at the limit, then redder and redder
    function alarm(value: real, limit: real): color {
        return mix(yellow, danger, limit >= 99 ? 1 : Math.max(0, Math.min(1, (value - limit) / (99 - limit))));
    }

    // Colour of a temperature, from how near it is to its limit: cyan while cool, amber when warm, red near the limit
    function heat(level: real): color {
        return level < 0.7 ? mix(water, peak, Math.max(0, (level - 0.45) / 0.25))
                           : mix(peak, danger, Math.min(1, (level - 0.7) / 0.2));
    }

    readonly property color violet: Bezel.Base.secondaryContainer
    readonly property color violetDark: Bezel.Base.containerHigh
}
