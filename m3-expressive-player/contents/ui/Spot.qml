import QtQuick
import "m3"
// Springs towards its rect, and is clamped so overshoot can never leave the parent.
Item {
    id: s
    property var r: null
    property string motion: "" // one spring for all four edges, so neighbours stay in step
    property real bounciness: 0.5
    property var last: [0, 0, 0, 0]
    property bool live: false
    function _accept(rect) {
        if (Array.isArray(rect) && rect.length >= 4
            && Number.isFinite(rect[0]) && Number.isFinite(rect[1])
            && Number.isFinite(rect[2]) && Number.isFinite(rect[3])) {
            last = [rect[0], rect[1], Math.max(0, rect[2]), Math.max(0, rect[3])]
        }
    }
    property bool shown: false
    // something that was hidden appears in place instead of flying in from its old rect
    onRChanged: {
        const appearing = !!r && !shown, was = live
        if (appearing) live = false
        _accept(r)
        live = was
        shown = !!r
    }
    Component.onCompleted: { _accept(r); shown = !!r }
    Timer { interval: 250; running: true; onTriggered: s.live = true }
    M3Spring { id: sx; bounciness: s.bounciness; token: s.motion || "defaultSpatial"; target: s.last[0]; immediate: !s.live; epsilon: 0.1 }
    M3Spring { id: sy; bounciness: s.bounciness; token: s.motion || "defaultSpatial"; target: s.last[1]; immediate: !s.live; epsilon: 0.1 }
    M3Spring { id: sw; bounciness: s.bounciness; token: s.motion || "defaultSpatial"; target: s.last[2]; immediate: !s.live; epsilon: 0.1 }
    M3Spring { id: sh; bounciness: s.bounciness; token: s.motion || "defaultSpatial"; target: s.last[3]; immediate: !s.live; epsilon: 0.1 }
    readonly property real pw: parent ? parent.width : 0
    readonly property real ph: parent ? parent.height : 0
    width: Math.max(0, Math.min(sw.value, pw))
    height: Math.max(0, Math.min(sh.value, ph))
    x: Math.max(0, Math.min(sx.value, pw - width))
    y: Math.max(0, Math.min(sy.value, ph - height))
    opacity: r ? 1 : 0
    scale: r ? 1 : 0.7
    visible: opacity > 0 && width > 0 && height > 0
    Behavior on opacity { NumberAnimation { duration: M3Motion.defaultEffects.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: M3Motion.defaultEffects.curve } }
    Behavior on scale { NumberAnimation { duration: M3Motion.fastSpatial.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: M3Motion.fastSpatial.curve } }
}
