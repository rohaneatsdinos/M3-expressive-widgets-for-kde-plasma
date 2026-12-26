import QtQuick
import "m3"
import org.kde.kirigami as Kirigami

// one wide pill that divides into several buttons, shared by every tab
Item {
    id: bar
    property var p
    property var icons: []          // first is the main button
    property bool split: false
    property bool square: false
    signal tapped(int i)
    property int held: -1
    // glide in the dialogue's direction with subtle spring lag inside body (total travel ~1.75u)
    readonly property bool enterBusy: enter.running
    M3Slide {
        id: enter
        shown: bar.p.showSplit
        dirX: bar.p.dirX
        dirY: bar.p.dirY
        travel: bar.p.u * 0.60
        openStiffness: 265
    }
    opacity: enter.alpha
    transform: Translate { x: enter.xOffset; y: enter.yOffset }
    // fab: rest as a small square button, stretch into the bar when split
    property bool fab: false
    M3Spring { id: stretch; target: bar.split || !bar.fab ? 1 : 0; stiffness: target ? 240 : 260; damping: target ? M3Motion.controlDamping : M3Motion.closeDamping; epsilon: 0.003 }
    readonly property real w: Math.max(0, Math.min(1.22, stretch.value))
    function mainWidth() { let m = width; for (let j = 1; j < n; j++) m -= extra(j) + gap * Math.min(1, kk); return fab ? height + (m - height) * w : m }
    function lead() { if (!fab) return 0; let used = mainWidth(); for (let j = 1; j < n; j++) used += extra(j) + gap * Math.min(1, kk); return width - used }
    x: Math.round(p.u); y: Math.round(p.u * 8.9); width: Math.round(p.u * 10); height: Math.round(p.u * 2.6)
    readonly property real k: divide.value
    readonly property real push: squeeze.value
    M3Spring { id: divide; target: bar.split ? 1 : 0; stiffness: target ? 240 : 260; damping: target ? M3Motion.controlDamping : M3Motion.closeDamping; epsilon: 0.003 }
    M3Spring { id: squeeze; target: bar.held >= 0 ? 1 : 0; stiffness: 320; damping: target ? M3Motion.squeezeDamping : M3Motion.closeDamping; epsilon: 0.003 }
    property int last: 0
    onHeldChanged: if (held >= 0) last = held
    // limits on the bounce: no negative widths, and the main button never vanishes
    readonly property real kk: Math.max(0, Math.min(1.24, k))
    readonly property int n: Math.max(2, icons.length)
    readonly property real gap: p.u * 0.35
    readonly property real share: (width - gap * (n - 1)) / n
    function extra(i) { return kk * (share + p.u * 0.6 * push * (last === i ? 1 : -1 / (n - 1))) }
    function before(i) { let x = lead(); for (let j = 0; j < i; j++) x += wide(j) + gap * Math.min(1, kk); return x }
    function wide(i) { return i > 0 ? Math.max(0, extra(i)) : mainWidth() }
    Repeater {
        model: bar.n
        Rectangle {
            id: btn
            required property int index
            x: bar.before(index); width: bar.wide(index); height: bar.height
            visible: index === 0 || (width > 1 && (bar.split || bar.k > 0.05))
            radius: area.pressed ? bar.p.u * 0.5 : (index === 0 && bar.fab && !bar.split) ? height * 0.3 : (index === 0 && bar.square) ? bar.p.u * 0.8 : height / 2
            // one filled action; the others are tonal
            color: index === 0 ? bar.p.app.primary : bar.p.app.card
            readonly property color ink: index === 0 ? bar.p.app.fgPrimary : bar.p.app.fgSurface
            clip: true
            Behavior on radius { M3Anim {} }
            scale: pop.value
            M3Press { id: pop; down: area.pressed }
            Behavior on color { M3Color {} }
            Rectangle {
                anchors.fill: parent; radius: parent.radius
                color: Qt.alpha(parent.ink, area.pressed ? 0.12 : area.containsMouse ? 0.08 : 0)
                Behavior on color { M3Color {} }
            }
            Item {
                id: btnIcon
                anchors.centerIn: parent
                anchors.alignWhenCentered: false
                width: Math.round(bar.p.u * 1.3)
                height: width
                property real turn: 0
                property bool _ready: false
                rotation: turn
                NumberAnimation { id: turnAnim; target: btnIcon; property: "turn"; to: 0; duration: M3Motion.animationsEnabled ? 240 : 0; easing.type: Easing.OutCubic }
                readonly property bool isFabMain: bar.fab && btn.index === 0
                readonly property bool isPlus: (bar.icons[btn.index] || "") === "list-add"
                readonly property bool splitState: bar.split
                Component.onCompleted: _ready = true
                onSplitStateChanged: {
                    if (!isFabMain || !_ready) return
                    turnAnim.stop()
                    if (!M3Motion.animationsEnabled) { turn = 0; return }
                    turn = splitState ? -90 : 90
                    turnAnim.start()
                }
                Kirigami.Icon {
                    anchors.fill: parent
                    smooth: true
                    source: btnIcon.isPlus ? Qt.resolvedUrl("icons/plus.svg") : (bar.icons[btn.index] || "")
                    isMask: true
                    color: btn.ink
                }
            }
            MouseArea {
                id: area
                hoverEnabled: true
                anchors.fill: parent
                onPressedChanged: bar.held = pressed ? parent.index : -1
                onClicked: bar.tapped(parent.index)
            }
        }
    }
}
