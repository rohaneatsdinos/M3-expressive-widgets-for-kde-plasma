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
    // Expressive spring tokens: [damping ratio, stiffness]
    readonly property var springs: ({
        fastSpatial: [0.6, 800], defaultSpatial: [0.8, 380], slowSpatial: [0.8, 200],
        fastEffects: [1, 3800], defaultEffects: [1, 1600], slowEffects: [1, 800] })

    // spring damping for a spec value, scaled by "Bounciness" (50% = the spec)
    function spatialDamping(spec) { return Math.max(0.2, Math.min(1, 1 - (1 - spec) * 2 * bounciness)) }

    // the eased tokens overshoot by the same setting
    function _over(y) { return 1 + (y - 1) * bounciness * 2 }

    function _token(ms, x1, y1, x2, y2) {
        return { duration: animationsEnabled ? ms : 0, curve: [x1, y1, x2, y2, 1.0, 1.0] }
    }

    readonly property var fastSpatial:    _token(350, 0.42, _over(1.67), 0.21, 0.90)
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
