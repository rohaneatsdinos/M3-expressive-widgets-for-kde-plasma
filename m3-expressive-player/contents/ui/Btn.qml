import QtQuick
import "m3"
Item {
    id: b
    property string icon
    property string label
    property string shape: ""
    property string mask: "" // used when shape is "custom"
    property string family
    property real rond: 0
    property color bg
    property color fg
    property color hoverBg: bg
    property color pressBg: Qt.darker(bg, 1.16)
    property string motion: "fastSpatial"
    property real glyphScale: 0.62
    property real bounciness: 0.5
    property bool interactive: true
    property real leftR: height / 2
    property real rightR: height / 2
    property bool held: false // stays true as long as the layout shows the button expanded
    property bool steady: false // never scales: the layout widens it instead
    property int arch: 0 // -1 round side left, 1 round side right, 0 off; the flat side keeps a small radius
    property bool upright: false // stacked group: leftR is the top, rightR the bottom
    readonly property bool down: b.interactive && m.pressed
    readonly property bool active: b.interactive && (m.pressed || held)
    property bool _ready: false
    Component.onCompleted: _ready = true
    onIconChanged: if (_ready) swapIn.restart()
    ParallelAnimation {
        id: swapIn
        NumberAnimation { target: face; property: "opacity"; from: 0.25; to: 1; duration: M3Motion.fastEffects.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: M3Motion.fastEffects.curve }
        NumberAnimation { target: face; property: "scale"; from: 0.6; to: 1; duration: M3Motion.fastSpatial.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: M3Motion.fastSpatial.curve }
    }
    signal clicked
    onClicked: if (shape && icon !== "next" && icon !== "prev") tapSpin.tap()
    TapSpin { id: tapSpin; shape: b.shape; held: b.active && !!b.shape; bounciness: b.bounciness }
    // Expressive fast-spatial springs for press and shape morph
    M3Spring {
        id: pop
        bounciness: b.bounciness
        token: "fastSpatial"
        target: b.shape || b.steady ? 1 : b.active ? 0.91 : b.interactive && m.containsMouse ? 1.03 : 1
        value: 1
    }
    M3Spring { id: l; bounciness: b.bounciness; token: b.motion; target: Math.max(0, b.leftR); epsilon: 0.1 }
    M3Spring { id: r; bounciness: b.bounciness; token: b.motion; target: Math.max(0, b.rightR); epsilon: 0.1 }
    Item {
        anchors.fill: parent
        scale: b.shape ? tapSpin.squashScale : pop.value
        Rectangle {
            visible: !b.shape; anchors.fill: parent; color: b.active ? b.pressBg : m.containsMouse ? b.hoverBg : b.bg
            Behavior on color { ColorAnimation { duration: M3Motion.fastEffects.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: M3Motion.fastEffects.curve } }
            readonly property real base: b.height * 0.1414
            function corner(side, own) { return b.arch && b.arch !== side ? base : Math.max(0, own) }
            topLeftRadius: corner(-1, l.value); bottomRightRadius: corner(1, r.value)
            topRightRadius: corner(1, b.upright ? l.value : r.value); bottomLeftRadius: corner(-1, b.upright ? r.value : l.value)
        }
        ShapeItem {
            id: back
            rotation: tapSpin.angle
            visible: !!b.shape && b.shape !== "custom"; anchors.centerIn: parent; width: Math.min(b.width, b.height); height: width
            name: b.shape || "circle"; color: b.active ? Qt.darker(b.bg, 1.1) : b.bg
        }
        Tinted {
            visible: b.shape === "custom"; anchors.centerIn: parent; width: back.width; height: width
            rotation: back.rotation; mask: b.mask; color: back.color
        }
        Row {
            id: face
            anchors.centerIn: parent; spacing: 4
            anchors.alignWhenCentered: !!b.label // whole pixels for text only; an icon sits exactly centred
            // an arch carries more weight on its flat side, so its icon leans that way
            anchors.horizontalCenterOffset: -b.arch * b.height * 0.021
            Glyph {
                kind: b.icon; color: b.fg
                width: b.label && b.width >= 64 ? 15 : Math.min(b.width, b.height) * (b.icon === "lyrics" ? 0.52 : b.shape ? 0.5 : b.glyphScale); height: width
                y: (face.height - height) / 2
            }
            Text {
                visible: !!b.label && b.width >= 64; text: b.label; color: b.fg; font.family: b.family; font.pixelSize: 11; font.weight: Font.Normal; font.variableAxes: ({ "ROND": b.rond, "wght": 500, "opsz": 11 })
                y: (face.height - height) / 2
                width: Math.max(0, Math.min(implicitWidth, b.width - 32)); elide: Text.ElideRight
            }
        }
    }
    MouseArea {
        id: m
        anchors.fill: parent
        enabled: b.interactive
        hoverEnabled: b.interactive
        cursorShape: b.interactive ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: b.clicked()
    }
}
