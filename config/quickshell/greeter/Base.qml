pragma Singleton
// Fixed copy of the default colours for the login screen (it runs as another user, without the nucleus settings).
import QtQuick
import Quickshell

Singleton {
    readonly property color background: "#080b0d"
    readonly property color shade: "#05080a"
    readonly property color surface: "#0f1416"
    readonly property color containerLow: "#151c1e"
    readonly property color container: "#1a2224"
    readonly property color containerHigh: "#232c2e"
    readonly property color containerHighest: "#2e3739"
    readonly property color fg: "#dfe4e5"
    readonly property color fgVariant: "#b9c3c5"
    readonly property color outline: "#899395"
    readonly property color outlineVariant: "#3a4446"
    readonly property color primary: "#e6b450"
    readonly property color fgPrimary: "#1a1405"
    readonly property color primaryContainer: "#2b2616"
    readonly property color fgPrimaryContainer: "#e6b450"
    readonly property color secondary: "#9fd3dc"
    readonly property color secondaryContainer: "#1f3640"
    readonly property color fgSecondaryContainer: "#9fd3dc"
    readonly property color tertiary: "#9ece6a"
    readonly property color error: "#f07178"
    readonly property color warning: "#ff9e64"
    readonly property int barHeight: 36
}
