import QtQuick
import "m3"

Item {
    id: s
    property var p
    readonly property var app: p.app
    property real ms: 0
    readonly property bool used: app.swRunning || ms > 0
    function fmt(v) { return p.pad(Math.floor(v / 60000)) + ":" + p.pad(Math.floor(v / 1000) % 60) + "." + p.pad(Math.floor(v / 10) % 100) }
    FrameAnimation { running: s.visible && s.p.open; onTriggered: s.ms = s.app.elapsed() }
    // digits get equal cells so they don't jitter; ":" and "." stay narrow
    TextMetrics { id: zero; text: "0"; font { family: s.p.fam; pixelSize: s.p.u * 2.6 } }
    Row {
        anchors.horizontalCenter: parent.horizontalCenter
        y: s.app.laps.length ? s.p.u : s.p.u * 3.2
        scale: Math.min(1, s.p.u * 10 / Math.max(1, width)) * beat.value
        // the time bumps gently on start, pause and reset (not on lap)
        M3Spring { id: beat; target: 1; damping: M3Motion.pressDamping; epsilon: 0.003 }
        Behavior on y { NumberAnimation { duration: M3Motion.animationsEnabled ? 300 : 0; easing.type: Easing.OutCubic } }
        Repeater {
            model: s.fmt(s.ms).length
            Text {
                required property int index
                readonly property string ch: s.fmt(s.ms).charAt(index)
                width: ch === ":" || ch === "." ? implicitWidth : zero.advanceWidth
                horizontalAlignment: Text.AlignHCenter
                text: ch
                color: s.app.fgSurface
                font: zero.font
            }
        }
    }
    // appending to a ListModel leaves the older boxes alone
    ListModel { id: boxes }
    function sync() {
        if (app.laps.length < boxes.count) boxes.clear()
        while (boxes.count < app.laps.length) boxes.append({ at: app.laps[boxes.count].at, split: app.laps[boxes.count].split })
    }
    Connections { target: s.app; function onLapsChanged() { s.sync() } }
    Component.onCompleted: sync()
    ListView {
        id: list
        x: s.p.u; y: s.p.u * 4.4; width: s.p.u * 10; height: s.p.u * 3.8
        orientation: ListView.Horizontal; spacing: s.p.u * 0.35; clip: true
        model: boxes
        onCountChanged: Qt.callLater(positionViewAtEnd)
        delegate: Item {
            id: box
            required property int index
            required property real at
            required property real split
            property real grow: 1
            width: s.p.u * 4.3; height: s.p.u * 3.8
            // same motion as the dialog opening: thin bar, tall pill, then full card
            ListView.onAdd: intro.start()
            M3Anim { id: intro; target: box; property: "grow"; from: 0; to: 1; token: M3Motion.defaultSpatial }
            Rectangle {
                width: s.p.u * 0.4 + (parent.width - s.p.u * 0.4) * box.grow
                height: parent.height * (0.9 + 0.1 * Math.min(1, box.grow))
                anchors.verticalCenter: parent.verticalCenter
                radius: Math.min(width / 2, s.p.u)
                color: s.app.card
                clip: true
                Text {
                    x: (box.width - width) / 2; anchors.verticalCenter: parent.verticalCenter
                    opacity: Math.max(0, Math.min(1, box.grow * 2 - 1))
                    horizontalAlignment: Text.AlignHCenter
                    text: s.p.pad(box.index + 1) + "\n+" + s.fmt(box.split) + "\n" + s.fmt(box.at)
                    color: s.app.fgSurface
                    font { family: s.p.fam; pixelSize: s.p.u * 0.72 }
                }
            }
        }
    }
    readonly property bool enterBusy: swSplit.enterBusy
    SplitBar {
        id: swSplit
        p: s.p
        split: s.used
        square: s.app.swRunning
        icons: [s.app.swRunning ? "media-playback-pause" : "media-playback-start", "flag", "view-refresh"]
        onTapped: i => { if (i === 0) s.app.swToggle(); else if (i === 1) s.app.lap(); else s.app.swReset(); s.ms = s.app.elapsed(); if (i !== 1) beat.kick(1.0 * M3Motion.bounciness) }
    }
}
