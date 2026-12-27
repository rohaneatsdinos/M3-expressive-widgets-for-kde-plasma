import QtQuick
import "."

// A rectangle that springs to wherever the layout wants it: set tx, ty, tw, th and show.
Item {
    id: b
    property real tx: 0
    property real ty: 0
    property real tw: 0
    property real th: 0
    property bool show: true
    property string token: ""     // "" = calm, or an expressive spring for text and icons
    property bool live: false       // false while the widget is first being laid out

    x: sx.value; y: sy.value
    width: Math.max(0, sw.value); height: Math.max(0, sh.value)
    opacity: Math.max(0, Math.min(1, sf.value))
    visible: opacity > 0.01

    M3Spring { id: sx; target: b.tx; epsilon: 0.2; immediate: !b.live; token: b.token || "defaultSpatial"; stiffness: b.token ? spec[1] : 300; damping: b.token ? M3Motion.spatialDamping(spec[0]) : 1 }
    M3Spring { id: sy; target: b.ty; epsilon: 0.2; immediate: !b.live; token: b.token || "defaultSpatial"; stiffness: b.token ? spec[1] : 300; damping: b.token ? M3Motion.spatialDamping(spec[0]) : 1 }
    M3Spring { id: sw; target: b.tw; epsilon: 0.2; immediate: !b.live; token: b.token || "defaultSpatial"; stiffness: b.token ? spec[1] : 300; damping: b.token ? M3Motion.spatialDamping(spec[0]) : 1 }
    M3Spring { id: sh; target: b.th; epsilon: 0.2; immediate: !b.live; token: b.token || "defaultSpatial"; stiffness: b.token ? spec[1] : 300; damping: b.token ? M3Motion.spatialDamping(spec[0]) : 1 }
    M3Spring { id: sf; token: "defaultEffects"; target: b.show ? 1 : 0; immediate: !b.live }
}
