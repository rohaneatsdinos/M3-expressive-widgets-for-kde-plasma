import QtQuick
import "m3"
Item {
    id: c
    property real progress: 0
    property int look: 0          // 0 wavy, 1 straight, 2 thick, 3 dotted, 4 zigzag
    property string handle: "bar" // none, dot, bar, arrow or custom
    property string handleImage: "" // custom handle picture
    property int handleAngle: 0    // degrees, custom handle only
    property bool playing: false
    property color color
    property bool vertical: false // fills from the bottom up
    property real phase: 0
    property real swell: playing ? 1 : 0 // the wave settles flat on pause and rises on play
    Behavior on swell { NumberAnimation { duration: M3Motion.slowEffects.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: M3Motion.slowEffects.curve } }
    property bool interactive: true
    signal seek(real f)

    readonly property string effectiveHandle: handle === "custom" ? (handlePicture.status === Image.Ready ? "custom" : "bar")
        : ["none", "dot", "arrow"].indexOf(handle) >= 0 ? handle : "bar"
    readonly property bool shaped: effectiveHandle !== "bar" && effectiveHandle !== "none"
    readonly property real knob: shaped ? Math.min(effectiveHandle === "custom" ? 22 : 18, Math.max(0, vertical ? width : height)) : 4
    readonly property real inset: knob / 2 + 3
    readonly property real length: vertical ? height : width
    readonly property real clampedProgress: Number.isFinite(progress) ? Math.max(0, Math.min(1, progress)) : 0
    property real dragged: -1   // fraction under the pointer while dragging, else -1
    property real sought: -1    // where we asked to go, shown until the player gets there
    property string track: ""
    onTrackChanged: sought = -1
    onProgressChanged: if (sought >= 0 && Math.abs(progress - sought) < 0.02) sought = -1
    Timer { id: giveUp; interval: 2500; onTriggered: c.sought = -1 }
    readonly property real at: inset + Math.max(0, length - 2 * inset) * (dragged >= 0 ? dragged : sought >= 0 ? sought : clampedProgress)

    function repaint() {
        if (width > 0 && height > 0 && visible) canvas.requestPaint()
    }
    onAtChanged: repaint()
    onPhaseChanged: repaint()
    onSwellChanged: repaint()
    onColorChanged: repaint()
    onLookChanged: repaint()
    onEffectiveHandleChanged: repaint()
    onVerticalChanged: repaint()
    onWidthChanged: repaint()
    onHeightChanged: repaint()
    onVisibleChanged: if (visible) repaint()

    // Throttled ~30fps timer instead of 60-240Hz FrameAnimation to reduce Canvas churn in plasmashell
    property real _lastMs: 0
    Timer {
        interval: 33
        repeat: true
        running: c.swell > 0 && c.visible && c.opacity > 0 && c.width > 0 && c.height > 0 && (c.look === 0 || c.look === 4)
        onRunningChanged: c._lastMs = Date.now()
        onTriggered: {
            const now = Date.now()
            const dt = Math.min(0.05, Math.max(0.001, (now - c._lastMs) / 1000))
            c._lastMs = now
            c.phase = (c.phase + Math.PI * 2 * dt / 1.8) % (Math.PI * 2)
        }
    }
    Canvas {
        id: canvas
        anchors.fill: parent
        onPaint: {
            if (width <= 0 || height <= 0) return
            const g = getContext("2d"), len = c.length, cross = c.vertical ? width : height, m = cross / 2, x = c.at
            const thick = c.look === 2 ? 10 : 4, gap = c.knob / 2 + 3, start = thick / 2 + 1, stop = len - thick / 2 - 1
            g.reset()
            if (c.vertical) { g.translate(0, height); g.rotate(-Math.PI / 2) }
            g.lineCap = "round"; g.lineJoin = "round"; g.lineWidth = thick; g.strokeStyle = c.color; g.fillStyle = c.color
            const amp = Math.min(3, Math.max(0, m - thick / 2 - 0.5))
            const dy = i => {
                const t = i / 42 * Math.PI * 2 + c.phase
                if (c.look === 0) return Math.sin(t) * amp * c.swell
                if (c.look === 4) return Math.asin(Math.sin(t * 2)) / (Math.PI / 2) * amp * c.swell
                return 0
            }
            const step = c.look === 4 ? 2 : 3
            const run = (from, to, wavy) => {
                if (to <= from) return
                if (c.look === 3) {
                    for (let i = start; i <= to; i += 9) if (i >= from) { g.beginPath(); g.arc(i, m, 2.5, 0, Math.PI * 2); g.fill() }
                    return
                }
                g.beginPath(); g.moveTo(from, m + (wavy ? dy(from) : 0))
                if (wavy && c.swell > 0) {
                    for (let i = from + step; i < to; i += step) g.lineTo(i, m + dy(i))
                }
                g.lineTo(to, m + (wavy ? dy(to) : 0)); g.stroke()
            }
            run(start, x - gap, true)
            g.globalAlpha = 0.3; run(x + gap, stop, false); g.globalAlpha = 1
            if (c.effectiveHandle === "bar") {
                const barHalf = Math.min(9, Math.max(3, m - 2))
                g.lineWidth = 4; g.beginPath(); g.moveTo(x, m - barHalf); g.lineTo(x, m + barHalf); g.stroke()
            }
        }
    }
    Item {
        visible: c.shaped && c.knob > 0
        width: c.knob; height: c.knob
        x: c.vertical ? (c.width - width) / 2 : c.at - width / 2
        y: c.vertical ? c.height - c.at - height / 2 : (c.height - height) / 2
        ShapeItem {
            anchors.fill: parent
            visible: c.effectiveHandle !== "custom"
            name: c.effectiveHandle === "arrow" ? "arrow" : "circle"
            color: c.color
            // the arrow is drawn pointing up: turn it to point the way progress runs
            rotation: c.effectiveHandle === "arrow" && !c.vertical ? 90 : 0
        }
        Image {
            id: handlePicture
            anchors.fill: parent
            visible: c.effectiveHandle === "custom"
            source: c.handle === "custom" ? c.handleImage : ""
            sourceSize: Qt.size(64, 64); fillMode: Image.PreserveAspectFit
            asynchronous: true; smooth: true
            rotation: c.handleAngle
        }
    }
    MouseArea {
        anchors.fill: parent
        enabled: c.interactive
        cursorShape: c.interactive ? Qt.PointingHandCursor : Qt.ArrowCursor
        preventStealing: true
        function fraction(e) {
            const along = c.vertical ? c.height - e.y : e.x
            return Math.max(0, Math.min(1, (along - c.inset) / Math.max(1, c.length - 2 * c.inset)))
        }
        // the handle follows the pointer; the player is only told on release
        onPressed: e => c.dragged = fraction(e)
        onPositionChanged: e => { if (pressed) c.dragged = fraction(e) }
        onReleased: {
            if (c.dragged >= 0) {
                c.sought = c.dragged
                giveUp.restart()
                c.seek(c.dragged)
            }
            c.dragged = -1
        }
        onCanceled: c.dragged = -1
    }
}
