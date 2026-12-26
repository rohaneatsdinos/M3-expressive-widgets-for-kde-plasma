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
    x: p.u; y: p.u * 8.8; width: p.u * 10; height: p.u * 2.6
    readonly property real k: divide.value
    readonly property real push: squeeze.value
    M3Spring { id: divide; target: bar.split ? 1 : 0; stiffness: 300 }
    M3Spring { id: squeeze; target: bar.held >= 0 ? 1 : 0; stiffness: 600 }
    property int last: 0
    onHeldChanged: if (held >= 0) last = held
    // limits on the bounce: no negative widths, and the main button never vanishes
    readonly property real kk: Math.max(0, Math.min(1.12, k))
    readonly property int n: Math.max(2, icons.length)
    readonly property real gap: p.u * 0.35
    readonly property real share: (width - gap * (n - 1)) / n
    function extra(i) { return kk * (share + p.u * 0.6 * push * (last === i ? 1 : -1 / (n - 1))) }
    function before(i) { let x = 0; for (let j = 0; j < i; j++) x += wide(j) + gap * Math.min(1, kk); return x }
    function wide(i) {
        if (i > 0) return Math.max(0, extra(i))
        let w = width
        for (let j = 1; j < n; j++) w -= extra(j) + gap * kk
        return w
    }
    Repeater {
        model: bar.n
        Rectangle {
            required property int index
            x: bar.before(index); width: bar.wide(index); height: bar.height
            visible: index === 0 || (width > 1 && (bar.split || bar.k > 0.05))
            radius: area.pressed ? bar.p.u * 0.5 : (index === 0 && bar.square) ? bar.p.u * 0.8 : height / 2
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
            Kirigami.Icon { anchors.centerIn: parent; width: bar.p.u * 1.3; height: width; source: bar.icons[parent.index] || ""; isMask: true; color: parent.ink }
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
