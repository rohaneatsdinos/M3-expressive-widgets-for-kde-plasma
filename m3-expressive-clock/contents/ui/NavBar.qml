import QtQuick
import "m3"

// Connected button group: the chosen tab widens into a filled pill with its name,
// and the others give up the room. Pressing squeezes its neighbours.
Item {
    id: nav
    property var p
    readonly property real gap: p.u * 0.2
    width: p.u * 10; height: p.u * 2.2

    property var weights: [1, 1, 1]
    function report(i, w) { const a = weights.slice(); a[i] = w; weights = a }
    readonly property real total: weights[0] + weights[1] + weights[2]
    function before(i) { let x = 0; for (let j = 0; j < i; j++) x += (width - gap * 2) * weights[j] / total + gap; return x }

    Repeater {
        model: ["Alarm", "Timer", "Stopwatch"]
        Item {
            id: tab
            required property int index
            required property string modelData
            readonly property bool on: nav.p.tab === [1, 0, 2][index]
            readonly property real t: Math.max(0, Math.min(1, sel.value))
            function mix(a, b, k) { return Qt.rgba(a.r + (b.r - a.r) * k, a.g + (b.g - a.g) * k, a.b + (b.b - a.b) * k, 1) }
            readonly property color ink: mix(nav.p.app.fgSurface, nav.p.app.fgPrimary, t)
            readonly property color back: mix(nav.p.app.card, nav.p.app.primary, t)
            readonly property real chosen: sel.value
            readonly property real weight: Math.max(0.6, 1 + 1.8 * sel.value + 0.35 * push.value)
            // arrives after its neighbour
            // the farthest from the clock leads, so the buttons never cross
            readonly property bool shown: nav.p.stage > 1 + (nav.p.flip ? index : 2 - index)

            onWeightChanged: nav.report(index, weight)
            Component.onCompleted: nav.report(index, weight)
            x: nav.before(index)
            width: (nav.width - nav.gap * 2) * weight / nav.total
            height: nav.height
            opacity: Math.max(0, Math.min(1, enter.value * 1.5))
            scale: pop.value
            transform: Translate { x: nav.p.side * (1 - enter.value) * nav.p.u * 2.5 }
            M3Press { id: pop; down: touch.pressed }

            M3Spring { id: sel; target: tab.on ? 1 : 0; stiffness: 350 }
            M3Spring { id: push; target: touch.pressed ? 1 : 0; stiffness: 600 }
            M3Slide { id: enter; shown: tab.shown }

            // icon motion: one spring per gesture
            M3Spring { id: swing; stiffness: 500; damping: M3Motion.looseDamping; epsilon: 0.05; onValueChanged: icon.requestPaint() }
            M3Spring { id: flip; stiffness: 140; epsilon: 0.3; onValueChanged: icon.requestPaint() }
            M3Spring { id: hand; stiffness: 90; damping: Math.max(0.55, M3Motion.damping); epsilon: 0.3; onValueChanged: icon.requestPaint() }
            function play() {
                if (index === 0) swing.kick(450)             // the bells ring and die away
                else if (index === 1) flip.target += 180     // the glass turns over
                else hand.target += 360                      // the hand sweeps once
            }
            onInkChanged: icon.requestPaint()
            onBackChanged: icon.requestPaint()
            onOnChanged: icon.requestPaint()

            Rectangle {
                anchors.fill: parent
                // no Behavior here: it would restart every frame and trail behind the width
                readonly property real shaped: nav.p.u * 0.6 + (height / 2 - nav.p.u * 0.6) * tab.t
                radius: shaped + (nav.p.u * 0.4 - shaped) * Math.max(0, Math.min(1, push.value))
                color: tab.back
                Rectangle {
                    anchors.fill: parent; radius: parent.radius
                    color: Qt.alpha(tab.ink, touch.pressed ? 0.12 : touch.containsMouse ? 0.08 : 0)
                }
            }
            Row {
                anchors.centerIn: parent
                spacing: nav.p.u * 0.3 * Math.max(0, Math.min(1, sel.value))
                // Material icons on a 24 x 24 grid: outlined, or filled when selected
                Canvas {
                    id: icon
                    width: nav.p.u * 1.35; height: width
                    // the flip ends at 180, which looks the same as 0
                    readonly property real turned: flip.running ? flip.value - (flip.target - 180) : 0
                    rotation: tab.index === 1 ? turned : tab.index === 0 ? swing.value * 0.6 : 0
                    onPaint: {
                        const c = getContext("2d"), full = 2 * Math.PI, rad = Math.PI / 180
                        c.reset(); c.scale(width / 24, height / 24)
                        c.strokeStyle = tab.ink; c.fillStyle = tab.ink; c.lineWidth = 2; c.lineCap = "round"; c.lineJoin = "round"
                        function line(pts) { c.beginPath(); c.moveTo(pts[0], pts[1]); for (let i = 2; i < pts.length; i += 2) c.lineTo(pts[i], pts[i + 1]); c.stroke() }
                        if (tab.index === 1) {
                            line([6, 3, 18, 3]); line([6, 21, 18, 21])
                            c.beginPath(); c.moveTo(7, 3); c.lineTo(7, 7); c.lineTo(12, 12); c.lineTo(17, 7); c.lineTo(17, 3)
                            c.moveTo(7, 21); c.lineTo(7, 17); c.lineTo(12, 12); c.lineTo(17, 17); c.lineTo(17, 21); c.stroke()
                            if (tab.on) {
                                // mid-turn: the lower chamber fills; at rest: the upper one is full
                                const turning = flip.running
                                const sand = turning ? Math.max(0, Math.min(1, turned / 180)) : 1
                                const base = turning ? 21 : 3, dir = turning ? -1 : 1
                                c.save(); c.beginPath(); c.moveTo(7, base); c.lineTo(7, base + 4 * dir); c.lineTo(12, 12); c.lineTo(17, base + 4 * dir); c.lineTo(17, base); c.clip()
                                const h = 9 * sand
                                c.fillRect(0, turning ? 21 - h : 3, 24, h); c.restore()
                            }
                            return
                        }
                        const cy = 13
                        c.beginPath(); c.arc(12, cy, 8, 0, full)
                        if (tab.on) c.fill()
                        c.stroke()
                        // the hand turns about the dial's centre and stays inside it
                        c.strokeStyle = tab.on ? tab.back : tab.ink
                        const a = hand.value * rad
                        line([12, cy, 12 + 4.5 * Math.sin(a), cy - 4.5 * Math.cos(a)])
                        if (tab.index === 0) line([12, cy, 14.8, 14.8])
                        c.strokeStyle = tab.ink
                        if (tab.index === 2) { line([9.5, 2, 14.5, 2]); line([18.5, 6.5, 19.5, 5.5]) }
                        else for (const side of [-45, 45]) {
                            const mid = (side + swing.value - 90) * rad
                            c.beginPath(); c.arc(12, cy, 11, mid - 16 * rad, mid + 16 * rad); c.stroke()
                        }
                    }
                }
                Item {
                    // the name unrolls beside the icon
                    width: Math.max(0, Math.min(1, sel.value)) * Math.min(name.implicitWidth, Math.max(0, tab.width - nav.p.u * 2.1))
                    height: icon.height
                    clip: true
                    opacity: Math.max(0, Math.min(1, sel.value * 2 - 1))
                    Text {
                        id: name
                        width: Math.min(implicitWidth, Math.max(1, nav.p.u * 3.9))
                        height: parent.height
                        verticalAlignment: Text.AlignVCenter
                        fontSizeMode: Text.HorizontalFit
                        text: tab.modelData
                        color: tab.ink
                        font { family: nav.p.fam; pixelSize: nav.p.u * 0.8 }
                    }
                }
            }
            MouseArea {
                id: touch
                anchors.fill: parent
                hoverEnabled: true
                onClicked: { nav.p.tab = [1, 0, 2][tab.index]; tab.play() }
            }
        }
    }
}
