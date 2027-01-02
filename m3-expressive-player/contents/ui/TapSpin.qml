import QtQuick
import "m3"

// Press and turn, after the clock face: sink in while held, then a quarter turn
// that comes to rest where the shape sits upright. It never grows past rest.
Item {
    id: t
    property string shape
    property bool held: false
    property real bounciness: 0.5
    readonly property real squashScale: Math.min(1, squash.value)
    readonly property real angle: spin.value
    readonly property real bounce: Math.max(0, bounciness - 0.5) // still until the setting passes 50%

    function tap() {
        squash.kick(-(1.8 + 2.4 * bounce))
        // degrees after which this shape looks the same again
        const sides = /^(?:cookie|clover)-(\d+)/.exec(shape)
        // a picture only sits upright again after a full turn
        const step = sides ? 360 / Number(sides[1]) : shape === "custom" ? 360 : 90
        spin.target = Math.ceil((spin.target + 90 - 0.001) / step) * step
    }

    M3Spring { id: squash; target: t.held ? 0.95 : 1; value: 1; stiffness: 300; damping: 1 }
    M3Spring { id: spin; stiffness: 200; damping: 1 - 0.8 * t.bounce; epsilon: 0.05 }
}
