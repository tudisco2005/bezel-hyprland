pragma Singleton
// Settings not related to the look.
import QtQuick
import Quickshell
import qs.config as Nucleus

Singleton {
    // locale for time and date: "" = system locale, or e.g. "it_IT"
    readonly property string locale: ""
    readonly property string timeFormat: "HH:mm"
    readonly property string dateFormat: "ddd dd MMM"

    // warning thresholds (percent / degrees)
    readonly property int cpuWarning: 70
    readonly property int cpuCritical: 90
    readonly property int memWarning: 75
    readonly property int memCritical: 90
    readonly property int tempWarning: 75
    readonly property int tempCritical: 85
    readonly property int batteryWarning: 25
    readonly property int batteryCritical: 12
    // on battery, at this percent the power saver profile turns on by itself (back to the previous one when plugged in)
    readonly property int batterySaver: 20

    // CPU temperature: first hwmon whose driver name is in this list (AMD, Intel, ARM boards)
    readonly property var tempSensors: ["k10temp", "zenpower", "coretemp", "cpu_thermal"]


    // launcher web search ("?" prefix, and the last row of every app search): %s = what was typed
    readonly property var launcher: Nucleus.Config.runtime.launcher      // SUPER+I > Launcher
    readonly property string webSearch: ({
        duckduckgo: "https://duckduckgo.com/?q=%s",
        bing: "https://www.bing.com/search?q=%s",
        startpage: "https://www.startpage.com/do/search?q=%s",
        ecosia: "https://www.ecosia.org/search?q=%s"
    })[launcher.webSearchEngine] ?? "https://www.google.com/search?q=%s"

    // commands launched from the bar
    readonly property QtObject cmd: QtObject {
        readonly property string monitor: "kitty -1 --class kitty-float -e btop"
        readonly property string wifi: "kitty -1 --class kitty-float -e nmtui"
        readonly property string bluetooth: "kitty -1 --class kitty-float -e bluetui"
        readonly property string mixer: "hyprpwcenter"
    }
}
