import QtQuick
import "m3"
import org.kde.kirigami as Kirigami

Item {
    id: root
    property var app
    property bool open: false
    property bool flip: false
    // transparent margin so the overshoot is not cut off by the popup window
    readonly property real pad: Kirigami.Units.gridUnit * 0.3
    // how many parts of the content have started to arrive
    property int stage: 0
    // One timeline for the card, in milliseconds. Opening plays it forwards and
    // closing plays the very same motion backwards.
    readonly property int length: 450
    property real t: 0
    readonly property real fade: {          // over the first 180 ms
        const x = Math.max(0, Math.min(1, t / 180))
        return x < 0.5 ? 2 * x * x : 1 - 2 * (1 - x) * (1 - x)
    }
    readonly property real grow: {          // a spring that starts 30 ms in
        if (t >= length) return 1
        const x = Math.max(0, t - 30) / 1000, w = Math.sqrt(260)
        const z = Math.max(0.62, M3Motion.damping)
        if (z > 0.999) return 1 - (1 + w * x) * Math.exp(-w * x)
        const wd = w * Math.sqrt(1 - z * z)
        return 1 - Math.exp(-z * w * x) * (Math.cos(wd * x) + z * w / wd * Math.sin(wd * x))
    }
    NumberAnimation {
        id: timeline; target: root; property: "t"
        onFinished: if (!root.open) { root.stage = 0; root.closed() }
    }
    function play(to) {
        timeline.stop()
        timeline.to = to; timeline.duration = Math.abs(to - t)
        timeline.start()
    }
    onOpenChanged: {
        arrive.stop(); collapse.stop(); timeline.stop()
        ready = false
        if (!M3Motion.animationsEnabled) {
            t = open ? length : 0; stage = open ? 4 : 0
            if (!open) closed()
        } else if (open) {
            play(length)
            arrive.restart()
        } else collapse.start()
    }
    // when the opening first reaches full width; closing starts from here, because
    // replaying the settle that follows looks like waiting
    readonly property int arrival: {
        const z = Math.max(0.62, M3Motion.damping)
        return z > 0.999 ? 360 : 30 + 1000 * (Math.PI - Math.acos(z)) / Math.sqrt(260 * (1 - z * z))
    }
    // contents follow once the card has begun to widen, and leave before it narrows
    property bool ready: false
    Timer { id: arrive; interval: 120; onTriggered: root.ready = true }
    Timer {
        id: collapse; interval: 140
        onTriggered: {
            if (root.t === 0) { root.stage = 0; root.closed() }
            else { root.t = Math.min(root.t, root.arrival); root.play(0) }
        }
    }
    opacity: fade
    enabled: open
    // fade the card and its content as one picture
    layer.enabled: opacity < 1
    layer.smooth: true
    Timer {
        interval: root.open ? M3Motion.staggerStep : M3Motion.staggerStep * 0.4; repeat: true; triggeredOnStart: true
        running: root.open ? root.ready && root.stage < 4 : root.stage > 0
        onTriggered: root.stage += root.open ? 1 : -1
    }
    property int tab: 0
    signal closed
    width: p.width + 2 * pad; height: p.height + 2 * pad
    // only the width changes: height and corner radius are always the dialog's own
    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        anchors.left: root.flip ? undefined : parent.left
        anchors.leftMargin: root.pad
        anchors.rightMargin: root.pad
        anchors.right: root.flip ? parent.right : undefined
        width: Math.max(p.u * 4, Math.min(p.width + root.pad * 0.9, p.u * 4 + (p.width - p.u * 4) * root.grow))
        height: p.height
        radius: p.u * 2
        color: p.app.panel
        clip: true
// inset so sliding parts stay clear of the rounded corners
Item {
    id: window
    anchors.fill: parent
    anchors.leftMargin: p.u * 0.45; anchors.rightMargin: p.u * 0.45
    clip: true
Item {
    id: p
    // pinned to the clock's side, so nothing drifts while the card changes size
    x: root.flip ? window.width + u * 0.45 - width : -u * 0.45
    y: (window.height - height) / 2
    opacity: Math.max(0, Math.min(1, root.grow * 2 - 0.5))
    // where the clock is: -1 left, 1 right
    readonly property int side: root.flip ? 1 : -1
    readonly property var app: root.app
    readonly property real u: Kirigami.Units.gridUnit
    readonly property string fam: app.cfg.fontFamily
    width: u * 11.4; height: u * 14.5
    readonly property int stage: root.stage
    readonly property bool flip: root.flip
    property alias tab: root.tab
    readonly property bool open: root.open
    MouseArea { anchors.fill: parent }
    // 0 = setting, 1 = running
    property real k: app.active ? 1 : 0
    Behavior on k { M3Anim { token: M3Motion.defaultSpatial } }

    function pad(n) { return String(n).padStart(2, "0") }
    function store() { app.cfg.timerSeconds = mins.landing * 60 + secs.landing }

    // drag follows the pointer 1:1, then settles on the nearest number
    component Wheel: Item {
        id: w
        property real pos: 0
        readonly property int landing: ((Math.round(snap.running ? snap.to : pos) % 60) + 60) % 60
        readonly property int currentIndex: ((Math.round(pos) % 60) + 60) % 60
        readonly property real step: p.u * 1.8
        property real pulse: 1
        onCurrentIndexChanged: click.restart()
        NumberAnimation { id: click; target: w; property: "pulse"; from: 1 + 0.28 * M3Motion.bounciness; to: 1; duration: 110 }
        width: p.u * 4; height: p.u * 6.6
        clip: true
        function settle(to) { snap.stop(); snap.to = Math.round(to); snap.duration = Math.min(450, 90 + Math.abs(snap.to - pos) * 35); snap.start() }
        NumberAnimation { id: snap; target: w; property: "pos"; easing.type: Easing.OutBack; easing.overshoot: 2.8 * M3Motion.bounciness; onFinished: p.store() }
        Repeater {
            model: 5
            Text {
                required property int index
                readonly property int n: Math.round(w.pos) + index - 2
                readonly property real off: n - w.pos
                text: p.pad(((n % 60) + 60) % 60)
                width: w.width - p.u * 0.4; horizontalAlignment: Text.AlignHCenter; fontSizeMode: Text.HorizontalFit
                anchors.horizontalCenter: parent.horizontalCenter
                y: w.height / 2 + off * w.step - height / 2
                opacity: (p.k > 0.01 || typed.visible) && Math.abs(off) < 0.5 ? 0 : Math.max(0, 1 - Math.abs(off) * 0.65)
                scale: Math.abs(off) < 0.5 ? w.pulse : 0.8
                color: p.app.fgSurface
                font { family: p.fam; pixelSize: p.u * 2.3 }
            }
        }
        TapHandler {
            onTapped: e => {
                if (Math.abs(e.position.y - w.height / 2) > w.step / 2) return
                typed.text = p.pad(w.currentIndex); typed.visible = true
                typed.forceActiveFocus(); typed.selectAll()
            }
        }
        TextInput {
            id: typed
            visible: false
            anchors.centerIn: parent
            width: parent.width; horizontalAlignment: TextInput.AlignHCenter
            color: p.app.primary
            font { family: p.fam; pixelSize: p.u * 2.3 }
            maximumLength: 2; inputMethodHints: Qt.ImhDigitsOnly
            validator: IntValidator { bottom: 0; top: 59 }
            onTextEdited: if (acceptableInput) { w.pos = Number(text); p.store() }
            onEditingFinished: visible = false
            onActiveFocusChanged: if (!activeFocus) visible = false
        }
        DragHandler {
            target: null
            dragThreshold: 4
            xAxis.enabled: false
            property real from
            onActiveChanged: {
                if (active) { snap.stop(); from = w.pos }
                else w.settle(w.pos - Math.max(-12, Math.min(12, centroid.velocity.y / w.step * 0.12)))
            }
            onActiveTranslationChanged: if (active) w.pos = from - activeTranslation.y / w.step
        }
        WheelHandler {
            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
            property real acc: 0
            onWheel: e => {
                acc += e.angleDelta.y
                const unit = e.pixelDelta.y ? 40 : 120
                const n = Math.trunc(acc / unit)
                if (!n) return
                acc -= n * unit
                w.settle((snap.running ? snap.to : w.pos) - n)
            }
        }
    }

    // pages fade and slide in the direction of their tab
    component Page: Item {
        property int tabId
        readonly property var order: [1, 0, 2]
        // pages are laid out 12 units wide and trimmed by 0.3 on each side, above the tabs
        width: p.u * 12; height: p.u * 11.6; y: -p.u * 0.3
        x: Math.max(-1, Math.min(1, order[tabId] - order[p.tab])) * p.u * 0.5 - p.u * 0.3
        scale: p.tab === tabId ? 1 : 0.94
        opacity: p.tab === tabId ? 1 : 0
        enabled: p.tab === tabId   // a fading page must not take clicks
        visible: opacity > 0
        Behavior on x { M3Anim { token: M3Motion.defaultSpatial } }
        Behavior on opacity { M3Anim { token: M3Motion.defaultEffects } }
        Behavior on scale { M3Anim { token: M3Motion.defaultSpatial } }
    }
    NavBar { p: p; anchors.horizontalCenter: parent.horizontalCenter; y: p.u * 11.6 }
    // the pages arrive first, then the tabs
    Item {
    width: p.width; height: p.height
    x: p.side * (1 - body.value) * p.u * 2.5
    opacity: Math.max(0, Math.min(1, body.value * 1.5))
    M3Slide { id: body; shown: root.stage > 0 }
    Page { tabId: 2; StopwatchPage { p: p; anchors.fill: parent } }
    Page { tabId: 1; AlarmPage { p: p; anchors.fill: parent } }
    Page {
    tabId: 0
    Text { visible: false; anchors.horizontalCenter: parent.horizontalCenter; opacity: 1 - p.k; text: "Set timer"; color: p.app.fgSurface; font { family: p.fam; pixelSize: p.u * 1.1 } }
    Rectangle {
        x: p.u; y: p.u; width: p.u * 10; height: p.u * 7.4; radius: p.u * 1.8
        color: p.app.card
        opacity: 1 - p.k
        visible: !p.app.active || opacity > 0
        Row {
            anchors.centerIn: parent
            Wheel { id: mins; Component.onCompleted: pos = Math.floor(p.app.cfg.timerSeconds / 60) }
            Wheel { id: secs; Component.onCompleted: pos = p.app.cfg.timerSeconds % 60 }
        }
    }
    Canvas {
        id: ring
        x: p.u * 2.3; y: p.u; width: p.u * 7.4; height: width
        opacity: Math.min(1, p.k)
        scale: 0.6 + 0.4 * p.k
        visible: opacity > 0
        property real done: 0
        property real phase: 0
        M3Spring { id: wave; target: p.app.paused ? 0 : 1; stiffness: 120; onValueChanged: ring.requestPaint() }
        FrameAnimation {
            running: root.open && p.app.active && !p.app.paused
            onTriggered: {
                if (M3Motion.animationsEnabled) ring.phase = (ring.phase + frameTime * 4) % (2 * Math.PI)
                ring.done = Math.min(1, 1 - (p.app.deadline - Date.now()) / 1000 / p.app.total)
                ring.requestPaint()
            }
        }
        onVisibleChanged: if (visible) { done = p.app.total ? 1 - p.app.remaining / p.app.total : 0; requestPaint() }
        onPaint: {
            const c = getContext("2d"), mid = width / 2, R = mid - p.u * 0.6
            const full = 2 * Math.PI, end = full * done
            // starts at the right side and runs clockwise
            function arc(from, to, amp) {
                c.beginPath()
                function point(a) {
                    const rr = R + amp * Math.sin(9 * a + phase)
                    c.lineTo(mid + rr * Math.cos(a), mid + rr * Math.sin(a))
                }
                for (let a = from; a < to; a += 0.02) point(a)
                point(to)
                c.stroke()
            }
            c.reset(); c.lineWidth = p.u * 0.5; c.lineCap = "round"
            c.strokeStyle = p.app.card; arc(end > 0 ? end + 0.16 : 0, end > 0 ? full - 0.16 : full, 0)
            c.strokeStyle = p.app.primary; arc(0, end, p.u * 0.15 * wave.value)
        }
    }
    // the two numbers travel from the wheels into the ring
    Repeater {
        model: 2
        Text {
            required property int index
            readonly property int t: Math.ceil(p.app.remaining)
            visible: p.k > 0.01
            text: p.pad(!p.app.active ? (index ? secs : mins).currentIndex : index ? t % 60 : Math.floor(t / 60))
            x: parent.width / 2 + (index ? 2 : -2) * p.u * (1 - p.k) - width / 2
            y: p.u * 4.7 + (p.u * (index ? 5.9 : 3.5) - p.u * 4.7) * p.k - height / 2
            color: p.app.fgSurface
            font { family: p.fam; pixelSize: p.u * 2.3 }
        }
    }

    SplitBar {
        p: p
        split: p.app.active
        square: p.app.active && !p.app.paused
        icons: [square ? "media-playback-pause" : "media-playback-start", "view-refresh"]
        onTapped: i => i === 1 ? p.app.reset() : p.app.active ? p.app.togglePause() : (p.store(), p.app.start())
    }
}
    }
}
}
}
}
