import QtQuick
import QtQuick.Shapes

// Panel background that hangs from the bar: concave joins at the top, round corners at the bottom.
// On a side that touches the screen edge it flows into the frame with a concave corner instead.
Shape {
    id: root

    property bool joinLeft: true
    property bool joinRight: true
    property real drop: height

    readonly property string outline: {
        const r = Math.min(Theme.panelRadius, drop / 2);
        const j = Math.min(Theme.joinRadius, drop / 2);
        const f = Theme.frameSide;
        const l = joinLeft ? Theme.joinRadius : 0;
        const w = width - (joinRight ? Theme.joinRadius : 0);
        const left = joinLeft
            ? `M ${l - j} 0 A ${j} ${j} 0 0 1 ${l} ${j} L ${l} ${drop - r} A ${r} ${r} 0 0 0 ${l + r} ${drop}`
            : `M 0 0 L 0 ${drop + j} L ${f} ${drop + j} A ${j} ${j} 0 0 1 ${f + j} ${drop}`;
        const right = joinRight
            ? `L ${w - r} ${drop} A ${r} ${r} 0 0 0 ${w} ${drop - r} L ${w} ${j} A ${j} ${j} 0 0 1 ${w + j} 0`
            : `L ${w - f - j} ${drop} A ${j} ${j} 0 0 1 ${w - f} ${drop + j} L ${w} ${drop + j} L ${w} 0`;
        return `${left} ${right} Z`;
    }

    visible: drop > 1
    preferredRendererType: Shape.CurveRenderer

    ShapePath {
        strokeWidth: -1
        fillColor: Theme.night
        PathSvg { path: root.outline }
    }
}
