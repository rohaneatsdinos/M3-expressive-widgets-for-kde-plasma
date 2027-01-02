import QtQuick
import QtQuick.Shapes
import "shapes.js" as S

// View-only progress that follows the cover's outline, starting at 12 o'clock.
Item {
    id: ring
    property string name: "circle"
    property real corner: 0.1   // corner radius as a share of the width, for "none"
    property real progress: 0
    property real turn: 0      // the shape's current rotation
    property color color
    property real thickness: 4
    readonly property int steps: 360

    // points along a path made of M, C and Z commands on a 100 x 100 grid
    function trace(shape) {
        if (!shape || typeof shape.d !== "string") return []
        const tokens = shape.d.match(/[MCZ]|-?[\d.]+/g)
        if (!tokens || !tokens.length) return []
        const raw = []
        let i = 0, x = 0, y = 0, cmd = ""
        const num = () => parseFloat(tokens[i++])
        while (i < tokens.length) {
            if (/[MCZ]/.test(tokens[i])) cmd = tokens[i++]
            if (cmd === "M" && i + 1 < tokens.length) { x = num(); y = num(); raw.push([x, y]) }
            else if (cmd === "C" && i + 5 < tokens.length) {
                const a = num(), b = num(), c = num(), e = num(), f = num(), g = num()
                for (let k = 1; k <= 12; k++) {
                    const t = k / 12, u = 1 - t
                    raw.push([u*u*u*x + 3*u*u*t*a + 3*u*t*t*c + t*t*t*f, u*u*u*y + 3*u*u*t*b + 3*u*t*t*e + t*t*t*g])
                }
                x = f; y = g
            } else if (cmd !== "Z") {
                i++
            }
        }
        return raw
    }
    function roundedSquare(r) {
        const out = []
        const arc = (x, y, from) => {
            for (let k = 0; k <= 12; k++) {
                const a = (from + k * 7.5) * Math.PI / 180
                out.push([x + r * Math.cos(a), y + r * Math.sin(a)])
            }
        }
        arc(100 - r, r, -90); arc(100 - r, 100 - r, 0); arc(r, 100 - r, 90); arc(r, r, 180)
        return out
    }

    // the outline as equally spaced points on a 0..1 square, clockwise
    readonly property var outline: {
        const raw = name === "none" ? roundedSquare(corner * 100) : trace(S.all[name] || S.all.circle)
        if (raw.length < 2) return []
        const len = [0]
        let area = 0
        for (let k = 1; k <= raw.length; k++) {
            const p = raw[k - 1], q = raw[k % raw.length]
            len.push(len[k - 1] + Math.hypot(q[0] - p[0], q[1] - p[1]))
            area += p[0] * q[1] - q[0] * p[1]
        }
        const total = len[raw.length]
        if (!Number.isFinite(total) || total <= 0) return []
        const out = []
        for (let n = 0, k = 0; n < steps; n++) {
            const want = total * n / steps
            while (k + 1 < raw.length && len[k + 1] < want) k++
            const p = raw[k], q = raw[(k + 1) % raw.length], t = (want - len[k]) / (len[k + 1] - len[k] || 1)
            out.push([(p[0] + (q[0] - p[0]) * t) / 100, (p[1] + (q[1] - p[1]) * t) / 100])
        }
        if (area < 0) out.reverse()
        return out
    }
    // which point sits at each degree clockwise from the top
    readonly property var byAngle: {
        if (!outline.length) return []
        const table = new Array(360)
        outline.forEach((p, i) => {
            const a = Math.floor((Math.atan2(p[0] - 0.5, 0.5 - p[1]) * 180 / Math.PI + 360) % 360)
            if (table[a] === undefined) table[a] = i
        })
        let last = 0
        for (let a = 359; a >= 0; a--) {
            if (table[a] !== undefined) { last = table[a]; break }
        }
        for (let a = 0; a < 360; a++) {
            if (table[a] === undefined) table[a] = last
            last = table[a]
        }
        return table
    }
    function point(i) {
        const p = outline[((i % steps) + steps) % steps], half = thickness / 2
        return Qt.point(half + p[0] * Math.max(0, width - thickness), half + p[1] * Math.max(0, height - thickness))
    }
    function stretch(from, count) {
        if (!outline.length || count <= 0) return []
        const list = []
        for (let k = 0; k <= count; k++) list.push(point(from + k))
        return list
    }
    // Quantize to integer degrees so progress PathPolyline only rebuilds at ~18Hz instead of 60-144Hz
    readonly property int startDeg: Number.isFinite(turn) ? Math.round(((-turn % 360) + 360) % 360) % 360 : 0
    readonly property int start: byAngle.length ? (byAngle[startDeg] ?? 0) : 0
    readonly property int progCount: Number.isFinite(progress) ? Math.max(0, Math.min(steps, Math.round(progress * steps))) : 0
    readonly property var fullPath: visible && outline.length && width > 0 && height > 0 ? stretch(0, steps) : []
    readonly property var progressPath: visible && outline.length && progCount > 0 && width > 0 && height > 0 ? stretch(start, progCount) : []

    Shape {
        visible: ring.visible && ring.fullPath.length > 1
        anchors.fill: parent; rotation: ring.turn
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: Qt.alpha(ring.color, 0.25); strokeWidth: ring.thickness; fillColor: "transparent"
            capStyle: ShapePath.RoundCap; joinStyle: ShapePath.RoundJoin
            PathPolyline { path: ring.fullPath }
        }
        ShapePath {
            strokeColor: ring.progressPath.length > 1 ? ring.color : "transparent"; strokeWidth: ring.thickness; fillColor: "transparent"
            capStyle: ShapePath.RoundCap; joinStyle: ShapePath.RoundJoin
            PathPolyline { path: ring.progressPath }
        }
    }
}
