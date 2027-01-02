pragma Singleton
import QtQuick
import org.kde.kirigami as Kirigami

// Material 3 Expressive motion tokens.
//
// Spatial = position, size, scale, rotation, radius (overshoots).
// Effects = color and opacity (never overshoots).
// Kept stateless with respect to per-widget settings so multiple widget
// instances in plasmashell never overwrite each other's bounciness.
QtObject {
    // Kirigami reports 0 (or 1 ms) when animations are set to "Instant".
    readonly property bool animationsEnabled: Kirigami.Units.longDuration > 1

    // Expressive spring tokens: [damping ratio, stiffness]
    readonly property var springs: ({
        fastSpatial: [0.6, 800], defaultSpatial: [0.8, 380], slowSpatial: [0.8, 200],
        fastEffects: [1, 3800], defaultEffects: [1, 1600], slowEffects: [1, 800],
        smooth: [1, 900], press: [0.68, 500] })  // press: fitted to the reference recording

    // spring damping for a spec value, scaled by per-instance "bounciness" (0..1, 0.5 = the spec)
    function spatialDamping(spec, bounciness) {
        const b = Number.isFinite(bounciness) ? Math.max(0, Math.min(1, bounciness)) : 0.5
        return Math.max(0.2, Math.min(1, 1 - (1 - spec) * 2 * b))
    }

    function _over(y, bounciness) {
        const b = Number.isFinite(bounciness) ? Math.max(0, Math.min(1, bounciness)) : 0.5
        return 1 + (y - 1) * b * 2
    }

    function _token(ms, x1, y1, x2, y2) {
        return { duration: animationsEnabled ? ms : 0, curve: [x1, y1, x2, y2, 1.0, 1.0] }
    }

    readonly property var fastSpatial:    _token(350, 0.42, _over(1.67, 0.5), 0.21, 0.90)
    readonly property var defaultSpatial: _token(500, 0.38, _over(1.21, 0.5), 0.22, 1.00)
    readonly property var slowSpatial:    _token(650, 0.39, _over(1.29, 0.5), 0.35, 0.98)

    readonly property var fastEffects:    _token(150, 0.31, 0.94, 0.34, 1.00)
    readonly property var defaultEffects: _token(200, 0.34, 0.80, 0.34, 1.00)
    readonly property var slowEffects:    _token(300, 0.34, 0.88, 0.34, 1.00)

    readonly property int staggerStep: animationsEnabled ? 40 : 0

    readonly property var springFast:    ({ spring: 5.0, damping: 0.35, mass: 1.0 })
    readonly property var springDefault: ({ spring: 4.0, damping: 0.30, mass: 1.0 })
    readonly property var springSlow:    ({ spring: 2.5, damping: 0.28, mass: 1.0 })
}
