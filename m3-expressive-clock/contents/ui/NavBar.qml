import QtQuick
import "m3"

// Connected button group: the chosen tab widens into a filled pill with its name,
// and the others give up the room. Pressing squeezes its neighbours.
Item {
    id: nav
    property var p
    readonly property real gap: p.u * 0.2
    width: p.u * 9.6; height: p.u * 2

    property var weights: [1, 1, 1]
    function report(i, w) { const a = weights.slice(); a[i] = w; weights = a }
    // switched-off tabs take no room
    function on(i) { return p.app.shownTabs.indexOf([1, 0, 2][i]) >= 0 }
    readonly property real total: Math.max(0.1, [0, 1, 2].reduce((n, i) => n + (on(i) ? weights[i] : 0), 0))
    readonly property real room: width - gap * Math.max(0, p.app.shownTabs.length - 1)
    function before(i) { let x = 0; for (let j = 0; j < i; j++) if (on(j)) x += room * weights[j] / total + gap; return x }

    property var busyFlags: [false, false, false]
    readonly property bool busy: busyFlags[0] || busyFlags[1] || busyFlags[2]
    function setBusy(i, v) { if (busyFlags[i] === v) return; const a = busyFlags.slice(); a[i] = v; busyFlags = a }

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
            readonly property real weight: Math.max(0.6, 1 + 0.8 * sel.value + 0.15 * push.value)
            // direction-aware stagger: leading edge enters first, clock-side edge leaves first
            readonly property bool shown: nav.p.showNavTab(index)

            onWeightChanged: nav.report(index, weight)
            Component.onCompleted: { nav.report(index, weight); nav.setBusy(index, enter.running) }
            x: nav.before(index)
            visible: nav.on(index)
            width: nav.room * weight / nav.total
            height: nav.height
            opacity: enter.alpha
            scale: pop.value
            transform: Translate { x: enter.xOffset; y: enter.yOffset }
            M3Press { id: pop; down: touch.pressed }

            M3Spring { id: sel; target: tab.on ? 1 : 0; stiffness: 250; damping: M3Motion.controlDamping; epsilon: 0.003 }
            M3Spring { id: push; target: touch.pressed ? 1 : 0; stiffness: 320; damping: M3Motion.squeezeDamping; epsilon: 0.003 }
            M3Slide {
                id: enter
                shown: tab.shown
                dirX: nav.p.dirX
                dirY: nav.p.dirY
                travel: nav.p.u * 1.50
                onRunningChanged: nav.setBusy(tab.index, running)
            }

            // icon motion: smooth GPU transforms (never trigger per-frame Canvas repaints)
            M3Spring { id: swing; stiffness: 500; damping: M3Motion.looseDamping; epsilon: 0.05 }
            M3Spring { id: flip; stiffness: 140; epsilon: 0.3; onValueChanged: if (tab.index === 1) sand.requestPaint(); onRunningChanged: if (tab.index === 1) sand.requestPaint() }
            M3Spring { id: hand; stiffness: 170; damping: 1 - 0.18 * M3Motion.bounciness; epsilon: 0.2 }
            function play() {
                if (index === 0) swing.kick(450)             // the bells ring and die away
                else if (index === 1) flip.target += 180     // smooth 180° flip
                else hand.target += 360                      // smooth 360° sweep
            }
            function repaintIcons() {
                icon.requestPaint()
                if (index === 0) bells.requestPaint()
                if (index === 1) sand.requestPaint()
            }
            onInkChanged: repaintIcons()
            onBackChanged: repaintIcons()
            onOnChanged: repaintIcons()

            Rectangle {
                anchors.fill: parent
                // no Behavior here: it would restart every frame and trail behind the width
                // connected group: round outer ends, squarer inner sides; the chosen one is a full pill
                readonly property bool first: [0, 1, 2].find(i => nav.on(i)) === tab.index
                readonly property bool last: [2, 1, 0].find(i => nav.on(i)) === tab.index
                function corner(outer) {
                    const inner = nav.p.u * 0.5, rest = outer ? height / 2 : inner + (height / 2 - inner) * tab.t
                    return rest + (nav.p.u * 0.35 - rest) * Math.max(0, Math.min(1, push.value))
                }
                topLeftRadius: corner(first); bottomLeftRadius: corner(first)
                topRightRadius: corner(last); bottomRightRadius: corner(last)
                color: tab.back
                Rectangle {
                    anchors.fill: parent
                    topLeftRadius: parent.topLeftRadius; bottomLeftRadius: parent.bottomLeftRadius
                    topRightRadius: parent.topRightRadius; bottomRightRadius: parent.bottomRightRadius
                    color: Qt.alpha(tab.ink, touch.pressed ? 0.12 : touch.containsMouse ? 0.08 : 0)
                }
            }
            Row {
                anchors.centerIn: parent
                spacing: nav.p.u * 0.3 * Math.max(0, Math.min(1, sel.value))
                // Integer-sized icon container with pure GPU rotation for smooth zero-jitter icons
                Item {
                    id: iconBox
                    readonly property int sz: Math.max(16, Math.round(nav.p.u * 1.35))
                    readonly property real k: sz / 24
                    // the flip ends at 180, which looks the same as 0
                    readonly property real turned: flip.running ? flip.value - (flip.target - 180) : 0
                    width: sz; height: sz
                    smooth: true
                    transform: Rotation {
                        origin.x: iconBox.width / 2
                        origin.y: iconBox.height / 2
                        angle: tab.index === 0 ? swing.value * 0.6 : 0
                    }
                    Canvas {
                        id: icon
                        anchors.fill: parent
                        smooth: true
                        antialiasing: true
                        transform: Rotation {
                            origin.x: icon.width / 2
                            origin.y: icon.height / 2
                            angle: tab.index === 1 ? iconBox.turned : 0
                        }
                        onPaint: {
                            const c = getContext("2d"), full = 2 * Math.PI
                            c.reset(); c.scale(width / 24, height / 24)
                            c.strokeStyle = tab.ink; c.fillStyle = tab.ink; c.lineWidth = 2; c.lineCap = "round"; c.lineJoin = "round"
                            function line(pts) { c.beginPath(); c.moveTo(pts[0], pts[1]); for (let i = 2; i < pts.length; i += 2) c.lineTo(pts[i], pts[i + 1]); c.stroke() }
                            if (tab.index === 1) {
                                // symmetric hourglass outline: 180° rotation is seamless
                                line([6, 3, 18, 3]); line([6, 21, 18, 21])
                                c.beginPath(); c.moveTo(7, 3); c.lineTo(7, 7); c.lineTo(12, 12); c.lineTo(17, 7); c.lineTo(17, 3)
                                c.moveTo(7, 21); c.lineTo(7, 17); c.lineTo(12, 12); c.lineTo(17, 17); c.lineTo(17, 21); c.stroke()
                                return
                            }
                            const cy = 13
                            c.beginPath(); c.arc(12, cy, 8, 0, full)
                            if (tab.on) c.fill()
                            c.stroke()
                            if (tab.index === 0) {
                                // alarm clock hands
                                c.strokeStyle = tab.on ? tab.back : tab.ink
                                line([12, cy, 12, cy - 4.5])
                                line([12, cy, 14.8, 14.8])
                            } else {
                                // stopwatch crown and side pusher (rotating hand is GPU Rectangle below)
                                line([9.5, 2, 14.5, 2]); line([18.5, 6.5, 19.5, 5.5])
                            }
                        }
                    }
                    // Alarm bell arcs: pure GPU rotation, zero Canvas repaints during chime
                    Canvas {
                        id: bells
                        anchors.fill: parent
                        visible: tab.index === 0
                        smooth: true
                        antialiasing: true
                        transform: Rotation {
                            origin.x: bells.width / 2
                            origin.y: bells.height * 13 / 24
                            angle: swing.value
                        }
                        onPaint: {
                            const c = getContext("2d"), rad = Math.PI / 180, cy = 13
                            c.reset(); c.scale(width / 24, height / 24)
                            c.strokeStyle = tab.ink; c.lineWidth = 2; c.lineCap = "round"
                            for (const side of [-45, 45]) {
                                const mid = (side - 90) * rad
                                c.beginPath(); c.arc(12, cy, 11, mid - 16 * rad, mid + 16 * rad); c.stroke()
                            }
                        }
                    }
                    // Hourglass sand: mid-turn the lower chamber fills; at rest the upper one is full
                    Canvas {
                        id: sand
                        anchors.fill: parent
                        visible: tab.index === 1 && tab.on
                        smooth: true
                        antialiasing: true
                        transform: Rotation {
                            origin.x: sand.width / 2
                            origin.y: sand.height / 2
                            angle: tab.index === 1 ? iconBox.turned : 0
                        }
                        onPaint: {
                            const c = getContext("2d")
                            c.reset(); c.scale(width / 24, height / 24)
                            if (!tab.on) return
                            c.fillStyle = tab.ink
                            // mid-turn: the lower chamber fills; at rest: the upper one is full
                            const turning = flip.running
                            const fill = turning ? Math.max(0, Math.min(1, iconBox.turned / 180)) : 1
                            const base = turning ? 21 : 3, dir = turning ? -1 : 1
                            c.save(); c.beginPath(); c.moveTo(7, base); c.lineTo(7, base + 4 * dir); c.lineTo(12, 12); c.lineTo(17, base + 4 * dir); c.lineTo(17, base); c.clip()
                            const h = 9 * fill
                            c.fillRect(0, turning ? 21 - h : 3, 24, h); c.restore()
                        }
                    }
                    // Stopwatch hand: pure GPU Rectangle rotated around the exact dial centre
                    Item {
                        visible: tab.index === 2
                        x: 12 * iconBox.k; y: 13 * iconBox.k
                        width: 0; height: 0
                        rotation: hand.value
                        Rectangle {
                            width: Math.max(1.5, 2 * iconBox.k)
                            height: 4.5 * iconBox.k + width
                            radius: width / 2
                            x: -width / 2
                            y: -4.5 * iconBox.k - width / 2
                            color: tab.on ? tab.back : tab.ink
                            antialiasing: true
                        }
                    }
                }
                Item {
                    // the name unrolls beside the icon
                    width: Math.max(0, Math.min(1, sel.value)) * Math.min(name.implicitWidth, Math.max(0, tab.width - nav.p.u * 2.1))
                    height: iconBox.height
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
