import QtQuick
import "../m3"

// A list that feels physical: flicks, snaps to rows, and bounces at both ends.
Item {
    id: t
    default property alias content: flick.flickableData
    property alias contentHeight: flick.contentHeight
    property real step: 100
    property alias contentWidth: flick.contentWidth
    property bool horizontal: false
    readonly property real pos: horizontal ? flick.contentX : flick.contentY
    readonly property real end: Math.max(0, horizontal ? flick.contentWidth - flick.width
                                                       : flick.contentHeight - flick.height)
    function put(v) { if (horizontal) flick.contentX = v; else flick.contentY = v }
    function along(point) { return horizontal ? point.x : point.y }
    onHorizontalChanged: { halt(); flick.contentX = 0; flick.contentY = 0 }

    function go(y) {
        if (!spring.running) halt()    // mid-flight keeps its speed
        spring.target = Math.max(0, Math.min(end, y))
    }
    function snap() { go(Math.round(t.pos / step) * step) }

    onEndChanged: go(t.pos)
    onStepChanged: go(0)

    Flickable {
        id: flick
        anchors.fill: parent
        clip: true
        contentWidth: width
        interactive: false    // the MouseArea below does the dragging
    }
    M3Spring { id: spring; epsilon: 0.25; onValueChanged: t.put(value) }
    function halt() { spring.snap(t.pos) }
    Timer { id: pause; interval: 160 }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
        preventStealing: true    // the desktop must not take the drag away
        property real startY: 0
        property real startContent: 0
        property real lastY: 0
        property real lastTime: 0
        property real speed: 0      // pixels per millisecond, upwards
        property bool dragged: false
        property var card: null

        function cardAt(x, y) {
            let item = flick.contentItem, p = mapToItem(item, x, y)
            while (item) {
                const next = item.childAt(p.x, p.y)
                if (next && next.poke) return next
                if (next) p = item.mapToItem(next, p.x, p.y)
                item = next
            }
            return null
        }
        function release() {
            if (card) card.held = false
            card = null
        }
        onPressed: mouse => {
            halt()
            startY = lastY = along(mouse)
            startContent = t.pos
            lastTime = Date.now()
            speed = 0
            dragged = false
            card = cardAt(mouse.x, along(mouse))
            if (card) card.held = true
        }
        onPositionChanged: mouse => {
            if (!dragged && Math.abs(along(mouse) - startY) < 6) return
            dragged = true
            release()
            let y = startContent + startY - along(mouse)
            // past an end the list follows at a third of the speed
            if (y < 0) y /= 3
            else if (y > t.end) y = t.end + (y - t.end) / 3
            t.put(y)
            const now = Date.now()
            speed = (lastY - along(mouse)) / Math.max(1, now - lastTime)
            lastY = along(mouse)
            lastTime = now
        }
        onReleased: {
            if (card && !dragged) card.poke()
            release()
            if (!dragged) { t.snap(); return }
            const fling = Date.now() - lastTime < 80 ? Math.max(-2.5, Math.min(2.5, speed)) * 180 : 0
            t.go(Math.round((t.pos + fling) / t.step) * t.step)
        }
        onCanceled: { release(); t.snap() }
        onWheel: wheel => {
            // Some mice report a notch as small or pixel steps, so any movement
            // moves a whole row; the pause stops one notch counting several times.
            const d = wheel.angleDelta.y || wheel.pixelDelta.y
            if (!d) return
            let notches = Math.trunc(d / 120)
            if (!notches) {
                if (pause.running) return
                notches = Math.sign(d)
                pause.start()
            }
            const from = spring.running ? spring.target : t.pos
            const to = from - notches * t.step
            // already at an end: a small push past it, then spring back
            if ((to < 0 && from <= 0) || (to > t.end && from >= t.end)) {
                halt()
                t.put(from - Math.sign(notches) * t.step * 0.18)
                t.go(from)
            } else t.go(Math.round(to / t.step) * t.step)
        }
    }
}
