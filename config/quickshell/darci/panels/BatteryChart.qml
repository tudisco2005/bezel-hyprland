import QtQuick
import qs.darci.common
import qs.darci.services

// Charge over the last hours: cyan while plugged in, amber on battery. The span grows with what is known,
// up to a day. Rest the mouse on it for the value at that moment.
Item {
    id: root

    readonly property var samples: BatteryHistory.samples
    readonly property real now: samples.length ? samples[samples.length - 1].at : 0
    readonly property int hours: {
        const known = samples.length ? (now - samples[0].at) / 3600 : 0;
        return [1, 3, 6, 12].find(h => known <= h) ?? 24;
    }
    readonly property real from: now - hours * 3600

    readonly property color onPlug: Theme.water
    readonly property color onBattery: Theme.peak

    readonly property int gutter: 30        // the percent labels on the right
    readonly property int plotTop: 24
    readonly property int plotHeight: 64
    readonly property real plotWidth: width - gutter

    function px(at: real): real { return (at - from) / (hours * 3600) * plotWidth; }
    function py(percent: real): real { return plotHeight - 1 - percent / 100 * (plotHeight - 2); }

    implicitHeight: plotTop + plotHeight + 18

    component Key: Row {
        property alias color: line.color
        property alias text: keyLabel.text
        spacing: 6
        Rectangle { id: line; width: 10; height: 2; radius: 1; anchors.verticalCenter: parent.verticalCenter }
        Label { id: keyLabel; color: Theme.dim; font.pixelSize: 11; font.weight: Font.Normal }
    }

    Label { text: root.hours === 1 ? "Last hour" : `Last ${root.hours} hours`; color: Theme.dim; font.pixelSize: 12 }
    Row {
        anchors.right: parent.right
        spacing: 12
        Key { color: root.onBattery; text: "On battery" }
        Key { color: root.onPlug; text: "Plugged in" }
    }

    Item {
        id: plot
        y: root.plotTop
        width: root.plotWidth
        height: root.plotHeight

        // Grid, with its percentages in the gutter
        Repeater {
            model: [0, 50, 100]
            Item {
                required property int modelData
                y: Math.round(root.py(modelData))
                width: plot.width
                Rectangle { width: parent.width; height: 1; color: Theme.hairline; opacity: 0.5 }
                Label {
                    x: plot.width + 6
                    y: -height / 2
                    text: `${parent.modelData}%`
                    color: Theme.dim
                    font.pixelSize: 10
                    font.weight: Font.Normal
                }
            }
        }

        Canvas {
            id: canvas
            anchors.fill: parent
            onPaint: {
                const ctx = getContext("2d");
                ctx.reset();
                ctx.lineWidth = 2;
                ctx.lineJoin = "round";
                ctx.lineCap = "round";
                const s = root.samples.filter(p => p.at >= root.from);
                // One stretch for every change of plug, and for every time the machine was off
                let i = 0;
                while (i < s.length) {
                    let j = i;
                    while (j + 1 < s.length && s[j + 1].at - s[j].at <= BatteryHistory.gap && s[j].plugged === s[i].plugged)
                        j++;
                    const color = s[i].plugged ? root.onPlug : root.onBattery;
                    if (j > i) {
                        const trace = () => {
                            ctx.beginPath();
                            for (let k = i; k <= j; k++)
                                ctx.lineTo(root.px(s[k].at), root.py(s[k].percent));
                        };
                        trace();
                        ctx.lineTo(root.px(s[j].at), height);
                        ctx.lineTo(root.px(s[i].at), height);
                        ctx.closePath();
                        ctx.fillStyle = Qt.alpha(color, 0.12);
                        ctx.fill();
                        trace();
                        ctx.strokeStyle = color;
                        ctx.stroke();
                    }
                    // the last point of a stretch is the first of the next one, unless there was a gap
                    i = j > i && j + 1 < s.length && s[j + 1].at - s[j].at <= BatteryHistory.gap ? j : j + 1;
                }
            }
            Component.onCompleted: requestPaint()
            Connections { target: root; function onSamplesChanged(): void { canvas.requestPaint(); } }
            Connections { target: Theme; function onWaterChanged(): void { canvas.requestPaint(); } }
        }

        // Now
        Rectangle {
            visible: root.samples.length > 0 && !hover.containsMouse
            x: plot.width - width / 2
            y: (root.samples.length ? root.py(root.samples[root.samples.length - 1].percent) : 0) - height / 2
            width: 8
            height: 8
            radius: 4
            color: Battery.plugged ? root.onPlug : root.onBattery
        }

        MouseArea {
            id: hover
            anchors.fill: parent
            hoverEnabled: true
            readonly property var nearest: {
                if (!containsMouse)
                    return null;
                const at = root.from + mouseX / width * root.hours * 3600;
                const best = root.samples.reduce((a, b) => !a || Math.abs(b.at - at) < Math.abs(a.at - at) ? b : a, null);
                return best && Math.abs(root.px(best.at) - mouseX) < 14 ? best : null;
            }
        }
        Rectangle {
            visible: hover.nearest !== null
            x: hover.nearest ? Math.round(root.px(hover.nearest.at)) : 0
            width: 1
            height: parent.height
            color: Theme.dim
            opacity: 0.6
        }
        Rectangle {
            visible: hover.nearest !== null
            x: hover.nearest ? root.px(hover.nearest.at) - 4 : 0
            y: hover.nearest ? root.py(hover.nearest.percent) - 4 : 0
            width: 8
            height: 8
            radius: 4
            color: hover.nearest?.plugged ? root.onPlug : root.onBattery
        }
        Rectangle {
            visible: hover.nearest !== null
            readonly property real wanted: hover.nearest ? root.px(hover.nearest.at) + 10 : 0
            x: wanted + width > plot.width ? wanted - width - 20 : wanted
            y: 4
            width: tip.implicitWidth + 16
            height: 24
            radius: 7
            color: Theme.raiseMore
            Numeral {
                id: tip
                anchors.centerIn: parent
                font.pixelSize: 12
                text: hover.nearest ? `${hover.nearest.percent}%  ${Qt.formatDateTime(new Date(hover.nearest.at * 1000), "HH:mm")}` : ""
            }
        }
    }

    // Start, middle, now
    Repeater {
        model: 3
        Label {
            required property int index
            x: Math.max(0, Math.min(root.plotWidth - width, root.plotWidth * index / 2 - width / 2))
            y: root.plotTop + root.plotHeight + 5
            text: index === 2 ? "now" : Qt.formatDateTime(new Date((root.from + root.hours * 1800 * index) * 1000), "HH:mm")
            color: Theme.dim
            font.pixelSize: 10
            font.weight: Font.Normal
        }
    }
}
