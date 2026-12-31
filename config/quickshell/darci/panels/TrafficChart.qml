import QtQuick
import qs.darci.common
import qs.darci.services

// One direction of the traffic over the last minutes, on a scale of its own.
// Rest the mouse on it for the rate at that moment.
Item {
    id: root

    property string icon
    property string title
    property color tint: Theme.water
    property real rate: 0
    property list<real> history: []
    property int samples: NetTraffic.samples
    property int sampleSeconds: NetTraffic.sampleSeconds
    property bool timeLabels: false

    readonly property int plotTop: 28
    readonly property int plotHeight: 58
    readonly property real step: width / (samples - 1)
    readonly property real peak: Math.max(0, ...history)
    // The top of the scale is a round figure above the peak, never less than 10 kB/s: silence has to look like it
    readonly property real ceiling: {
        const unit = Math.pow(10, Math.floor(Math.log10(Math.max(1e4, peak))));
        return [1, 2, 5, 10].map(n => n * unit).find(n => n >= peak) ?? 10 * unit;
    }

    function px(index: int): real { return (samples - history.length + index) * step; }
    function py(value: real): real { return plotHeight - 1 - value / ceiling * (plotHeight - 3); }

    implicitHeight: plotTop + plotHeight + (timeLabels ? 18 : 0)

    Row {
        height: 22
        spacing: 7
        Glyph { height: parent.height; text: root.icon; color: root.tint }
        Label { height: parent.height; text: root.title; color: Theme.dim }
        Numeral { height: parent.height; text: Format.rate(root.rate); font.pixelSize: 15 }
    }
    Label {
        anchors.right: parent.right
        height: 22
        text: `scale ${Format.rate(root.ceiling)}`
        color: Theme.dim
        font.pixelSize: 11
        font.weight: Font.Normal
    }

    Item {
        id: plot
        y: root.plotTop
        width: root.width
        height: root.plotHeight

        Repeater {
            model: 3
            Rectangle {
                required property int index
                y: Math.round((plot.height - 1) * index / 2)
                width: plot.width
                height: 1
                color: Theme.hairline
                opacity: 0.5
            }
        }

        Canvas {
            id: canvas
            anchors.fill: parent
            onPaint: {
                const ctx = getContext("2d");
                ctx.reset();
                const h = root.history;
                if (h.length < 2)
                    return;
                const trace = () => {
                    ctx.beginPath();
                    for (let i = 0; i < h.length; i++)
                        ctx.lineTo(root.px(i), root.py(h[i]));
                };
                trace();
                ctx.lineTo(width, height);
                ctx.lineTo(root.px(0), height);
                ctx.closePath();
                ctx.fillStyle = Qt.alpha(root.tint, 0.14);
                ctx.fill();
                trace();
                ctx.lineWidth = 2;
                ctx.lineJoin = "round";
                ctx.strokeStyle = root.tint;
                ctx.stroke();
            }
            Component.onCompleted: requestPaint()
            Connections {
                target: root
                function onHistoryChanged(): void { canvas.requestPaint(); }
                function onTintChanged(): void { canvas.requestPaint(); }
            }
        }

        MouseArea {
            id: hover
            anchors.fill: parent
            hoverEnabled: true
            readonly property int index: {
                const i = Math.round(mouseX / root.step) - (root.samples - root.history.length);
                return containsMouse && i >= 0 && i < root.history.length ? i : -1;
            }
        }
        Rectangle {
            visible: hover.index >= 0
            x: Math.round(root.px(hover.index))
            width: 1
            height: parent.height
            color: Theme.dim
            opacity: 0.6
        }
        Rectangle {
            visible: hover.index >= 0
            readonly property real wanted: root.px(hover.index) + 10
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
                text: {
                    if (hover.index < 0)
                        return "";
                    const ago = (root.history.length - 1 - hover.index) * root.sampleSeconds;
                    return `${Format.rate(root.history[hover.index])}  ${ago === 0 ? "now" : `${ago >= 60 ? `${Math.floor(ago / 60)} min ` : ""}${ago % 60} s ago`}`;
                }
            }
        }
    }

    Repeater {
        model: root.timeLabels ? [`${Math.round(root.samples * root.sampleSeconds / 60)} min ago`, "now"] : []
        Label {
            required property int index
            required property string modelData
            x: index * (root.width - width)
            y: root.plotTop + root.plotHeight + 4
            text: modelData
            color: Theme.dim
            font.pixelSize: 10
            font.weight: Font.Normal
        }
    }
}
