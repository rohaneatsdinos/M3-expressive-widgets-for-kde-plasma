import QtQuick
import "."

// One damped spring for everything that moves. Set "target" and read "value".
// Changing the target mid-flight keeps the velocity, so quick presses flow together.
QtObject {
    id: s
    property real target: 0
    property real value: 0
    property real velocity: 0
    property real bounciness: 0.5               // per-instance 0..1 setting
    property string token: "defaultSpatial"    // one of M3Motion.springs
    readonly property var spec: M3Motion.springs[token] || M3Motion.springs.defaultSpatial
    property real stiffness: spec[1]
    // effects never overshoot; spatial bounce follows the per-instance "Bounciness" setting
    property real damping: spec[0] >= 1 ? 1 : M3Motion.spatialDamping(spec[0], bounciness)
    property real epsilon: 0.001
    readonly property bool running: _clock.running

    property bool immediate: false            // follow the target with no motion
    function start() {
        if (!Number.isFinite(target)) { _clock.running = false; velocity = 0; return }
        if (!Number.isFinite(value)) { value = target; velocity = 0; _clock.running = false; return }
        if (!M3Motion.animationsEnabled || immediate) { _clock.running = false; value = target; velocity = 0; return }
        if (Math.abs(target - value) < epsilon && Math.abs(velocity) < epsilon * 20) {
            _clock.running = false; value = target; velocity = 0; return
        }
        _clock.running = true
    }
    function kick(v) {
        if (M3Motion.animationsEnabled && Number.isFinite(v)) { velocity += v; start() }
    }
    function snap(v) {
        if (!Number.isFinite(v)) return
        target = v; _clock.running = false; velocity = 0; value = v
    }

    onTargetChanged: start()
    onImmediateChanged: if (immediate && Number.isFinite(target)) { _clock.running = false; velocity = 0; value = target }
    // start at rest on the target. Never assign "target" here: that would cut its binding.
    Component.onCompleted: {
        _clock.running = false
        velocity = 0
        if (Number.isFinite(target)) value = target
    }

    property FrameAnimation _clock: FrameAnimation {
        onTriggered: {
            if (!Number.isFinite(s.target) || !Number.isFinite(s.stiffness) || s.stiffness <= 0) {
                running = false; s.velocity = 0; return
            }
            if (!Number.isFinite(frameTime) || frameTime <= 0) return
            // fixed small steps keep the spring stable after a dropped frame
            let left = Math.min(frameTime, 0.05), x = Number.isFinite(s.value) ? s.value : s.target, v = Number.isFinite(s.velocity) ? s.velocity : 0
            const damp = Number.isFinite(s.damping) ? Math.max(0.05, Math.min(1, s.damping)) : 1
            const c = 2 * damp * Math.sqrt(s.stiffness)
            while (left > 0) {
                const dt = Math.min(left, 1 / 240)
                v += (s.stiffness * (s.target - x) - c * v) * dt
                x += v * dt
                left -= dt
            }
            const finite = Number.isFinite(x) && Number.isFinite(v)
            const done = !finite || (Math.abs(s.target - x) < s.epsilon && Math.abs(v) < s.epsilon * 20)
            s.velocity = done ? 0 : v
            if (done) running = false
            s.value = done ? s.target : x
        }
    }
}
