pragma Singleton
import QtQuick
import org.kde.kirigami as Kirigami

// Material 3 Expressive motion tokens.
//
//   Behavior on scale {
//       NumberAnimation {
//           duration: M3Motion.fastSpatial.duration
//           easing.type: Easing.BezierSpline
//           easing.bezierCurve: M3Motion.fastSpatial.curve
//       }
//   }
//
// Spatial = position, size, scale, rotation, radius (overshoots).
// Effects = color and opacity (never overshoots).
QtObject {
    // Kirigami reports 0 (or 1 ms) when animations are set to "Instant".
    readonly property bool animationsEnabled: Kirigami.Units.longDuration > 1

    // 0..1, set from the widget's "Bounciness" setting. 0.5 is the default.
    property real bounciness: 0.5
    // for M3Spring: 1 (no bounce) at 0, 0.6 at 0.5, 0.2 at 1
    readonly property real damping: 1 - 0.8 * bounciness
    // for small things (presses, bells, the face), which need more swing to be seen
    readonly property real looseDamping: Math.max(0.15, 1 - 1.4 * bounciness)
    // dialog container springs: matched visual overshoot across H (7.4u) and V (10.5u)
    // across the full 0..1 bounciness range, fitting cleanly inside TimerPanel.pad (0.85u)
    readonly property real cardDampingX: bounciness > 0 ? 1 - 0.41 * Math.pow(bounciness, 0.6) : 1
    readonly property real cardDampingY: bounciness > 0 ? 1 - 0.36 * Math.pow(bounciness, 0.6) : 1
    // directional element glide inside the dialog (overslides cleanly within the 0.7u margin)
    readonly property real slideDamping: bounciness > 0 ? 1 - 0.58 * Math.pow(bounciness, 0.60) : 1
    // smooth expressive button/tab resize, press release, and press squeeze:
    // more visible movement than linear damping, without harsh spikes or clamp hits
    readonly property real controlDamping: bounciness > 0 ? 1 - 0.55 * Math.pow(bounciness, 0.65) : 1
    readonly property real pressDamping: bounciness > 0 ? 1 - 0.64 * Math.pow(bounciness, 0.60) : 1
    readonly property real squeezeDamping: bounciness > 0 ? 1 - 0.46 * Math.pow(bounciness, 0.65) : 1
    // critically damped close so closing never bounces back open or swells
    readonly property real closeDamping: 0.96
    // the eased tokens overshoot by the same setting
    function _over(y) { return 1 + (y - 1) * bounciness * 2 }

    function _token(ms, x1, y1, x2, y2) {
        return { duration: animationsEnabled ? ms : 0, curve: [x1, y1, x2, y2, 1.0, 1.0] }
    }

    readonly property var fastSpatial:    _token(360, 0.40, bounciness > 0 ? 1 + 0.48 * Math.pow(bounciness, 0.70) * 1.65 : 1, 0.22, 0.94)
    readonly property var defaultSpatial: _token(500, 0.38, _over(1.21), 0.22, 1.00)
    readonly property var slowSpatial:    _token(650, 0.39, _over(1.29), 0.35, 0.98)

    readonly property var fastEffects:    _token(150, 0.31, 0.94, 0.34, 1.00)
    readonly property var defaultEffects: _token(200, 0.34, 0.80, 0.34, 1.00)
    readonly property var slowEffects:    _token(300, 0.34, 0.88, 0.34, 1.00)

    // Delay between siblings in a cascading entrance.
    readonly property int staggerStep: animationsEnabled ? 40 : 0

    // Presets for interruptible motion. SpringAnimation has no duration, so
    // gate the Behavior to honor "Instant":
    //
    //   Behavior on x {
    //       enabled: M3Motion.animationsEnabled && !dragHandler.active
    //       SpringAnimation {
    //           spring: M3Motion.springDefault.spring
    //           damping: M3Motion.springDefault.damping
    //           mass: M3Motion.springDefault.mass
    //           epsilon: 0.25   // pixels; use about 0.001 for scale or 0..1 values
    //       }
    //   }
    readonly property var springFast:    ({ spring: 5.0, damping: 0.35, mass: 1.0 })
    readonly property var springDefault: ({ spring: 4.0, damping: 0.30, mass: 1.0 })
    readonly property var springSlow:    ({ spring: 2.5, damping: 0.28, mass: 1.0 })
}
