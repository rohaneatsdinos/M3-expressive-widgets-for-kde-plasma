import QtQuick
import "."

// One damped spring for everything that moves. Set "target" and read "value".
// Changing the target mid-flight keeps the velocity, so quick presses flow together.
QtObject {
    id: s
    property real target: 0
    property real value: 0
    property real velocity: 0
    property string token: "defaultSpatial"    // one of M3Motion.springs
    readonly property var spec: M3Motion.springs[token]
    property real stiffness: spec[1]
    // effects never overshoot; spatial bounce follows the "Bounciness" setting
    property real damping: spec[0] >= 1 ? 1 : M3Motion.spatialDamping(spec[0])
    property real epsilon: 0.001
    readonly property bool running: _clock.running

    property bool immediate: false            // follow the target with no motion
    function start() {
        if (!M3Motion.animationsEnabled || immediate) { value = target; velocity = 0; return }
        _clock.running = true
    }
    function kick(v) { if (M3Motion.animationsEnabled) { velocity += v; start() } }
    function snap(v) { target = v; _clock.running = false; velocity = 0; value = v }

    onTargetChanged: start()
    onImmediateChanged: if (immediate) { _clock.running = false; velocity = 0; value = target }
    // start at rest on the target. Never assign "target" here: that would cut its binding.
    Component.onCompleted: { _clock.running = false; velocity = 0; value = target }

    property FrameAnimation _clock: FrameAnimation {
        onTriggered: {
            // fixed small steps keep the spring stable after a dropped frame
            let left = Math.min(frameTime, 0.05), x = s.value, v = s.velocity
            const c = 2 * s.damping * Math.sqrt(s.stiffness)
            while (left > 0) {
                const dt = Math.min(left, 1 / 240)
                v += (s.stiffness * (s.target - x) - c * v) * dt
                x += v * dt
                left -= dt
            }
            const done = Math.abs(s.target - x) < s.epsilon && Math.abs(v) < s.epsilon * 20
            s.velocity = done ? 0 : v
            if (done) running = false
            s.value = done ? s.target : x
        }
    }
}
