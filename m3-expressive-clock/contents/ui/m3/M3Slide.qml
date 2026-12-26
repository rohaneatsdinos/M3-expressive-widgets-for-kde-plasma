import QtQuick
import "."

// Directional Material 3 Expressive entrance/exit driven by a real damped spring.
// Elements start slightly behind their resting position (toward the clock), fade in
// quickly, glide in the dialogue's opening direction, overslide slightly, and spring
// back to rest. Closing glides back in the closing direction without swelling.
QtObject {
    id: s
    property bool shown: false
    property real dirX: 1
    property real dirY: 0
    property real travel: 0
    property real openStiffness: 290
    property real closeStiffness: 500
    property real openDamping: M3Motion.slideDamping
    property real closeDamping: M3Motion.closeDamping
    property int fadeInDuration: 115
    property int fadeOutDuration: 90

    readonly property real value: _pos.value
    property real alpha: 0
    readonly property real xOffset: (value - 1) * travel * dirX
    readonly property real yOffset: (value - 1) * travel * dirY
    readonly property bool running: _pos.running || _fade.running

    function _syncFade() {
        _fade.stop()
        if (!M3Motion.animationsEnabled) { alpha = shown ? 1 : 0; return }
        _fade.duration = shown ? fadeInDuration : fadeOutDuration
        _fade.to = shown ? 1 : 0
        _fade.start()
    }
    onShownChanged: _syncFade()
    // M3Spring.Component.onCompleted already sets value = target without breaking the binding.
    Component.onCompleted: alpha = shown ? 1 : 0

    property M3Spring _pos: M3Spring {
        target: s.shown ? 1 : 0
        stiffness: s.shown ? s.openStiffness : s.closeStiffness
        damping: s.shown ? s.openDamping : s.closeDamping
        epsilon: 0.005
    }
    property NumberAnimation _fade: NumberAnimation {
        target: s; property: "alpha"
        easing.type: Easing.BezierSpline
        easing.bezierCurve: M3Motion.fastEffects.curve
    }
}
