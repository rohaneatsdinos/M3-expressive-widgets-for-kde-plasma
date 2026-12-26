import QtQuick
import QtQuick.Effects
import "m3"
import org.kde.kirigami as Kirigami

Item {
    id: root
    property var app
    property bool open: false
    property bool flip: false
    property string vert: ""    // "top" or "bottom" when the card sits above or below
    // Opening direction unit vector: right=(1,0), left=(-1,0), top=(0,-1), bottom=(0,1)
    readonly property real dirX: vert ? 0 : (flip ? -1 : 1)
    readonly property real dirY: vert === "top" ? -1 : (vert === "bottom" ? 1 : 0)

    // never rest on a tab that is switched off
    function fixTab() { if (app && app.shownTabs.length && app.shownTabs.indexOf(tab) < 0) tab = app.shownTabs.indexOf(0) >= 0 ? 0 : app.shownTabs[0] }
    Component.onCompleted: fixTab()
    Connections { target: root.app; function onShownTabsChanged() { root.fixTab() } }

    // transparent margin so the card's full spring overshoot never clips or flat-tops
    // (rounded to integer pixels so restX/restY and the layer FBO stay pixel-exact)
    readonly property real pad: Math.round(Kirigami.Units.gridUnit * 0.85)
    // how many stagger steps have triggered (0..4)
    property int stage: 0
    // background pill fade-in (runs simultaneously with expand from t=0)
    property real cardAlpha: 0
    readonly property real cardOpacity: open ? cardAlpha : Math.min(cardAlpha, Math.max(0, Math.min(1, expand.value * 1.9)))
    readonly property real progress: expand.value
    readonly property bool animating: expand.running || cardFadeIn.running || body.running || headerSlide.running || navBar.busy || timerSplit.enterBusy || alarmPage.enterBusy || swPage.enterBusy || (!open && expand.value > 0.002)

    M3Spring {
        id: expand
        target: root.open ? 1 : 0
        stiffness: root.open ? 380 : 460
        damping: root.open ? (root.vert ? M3Motion.cardDampingY : M3Motion.cardDampingX) : M3Motion.closeDamping
        epsilon: 0.002
        onRunningChanged: if (!running && !root.open && value <= 0.005) root.finishClose()
    }
    NumberAnimation {
        id: cardFadeIn
        target: root; property: "cardAlpha"; to: 1
        duration: M3Motion.animationsEnabled ? 120 : 0
        easing.type: Easing.BezierSpline
        easing.bezierCurve: M3Motion.fastEffects.curve
    }
    function finishClose() {
        cardFadeIn.stop()
        cardAlpha = 0
        stage = 0
        root.closed()
    }
    onOpenChanged: {
        fixTab()
        cardFadeIn.stop()
        if (!M3Motion.animationsEnabled) {
            // update value/velocity directly so expand.target stays bound
            expand.velocity = 0
            expand.value = open ? 1 : 0
            cardAlpha = open ? 1 : 0
            stage = open ? 4 : 0
            if (!open) root.closed()
            return
        }
        if (open) {
            // keep current visual opacity if re-opened mid-close
            cardAlpha = Math.max(0, Math.min(1, expand.value * 1.9, cardAlpha))
            cardFadeIn.start()
        } else if (expand.value <= expand.epsilon) {
            finishClose()
        }
    }

    // Stagger steps: fast crisp wave moving in the direction of the dialogue
    Timer {
        interval: root.open ? 22 : 12
        repeat: true
        triggeredOnStart: true
        running: M3Motion.animationsEnabled && (root.open ? root.stage < 4 : root.stage > 0)
        onTriggered: root.stage += root.open ? 1 : -1
    }

    property int tab: 0
    signal closed
    enabled: open
    width: p.width + 2 * pad
    height: p.height + 2 * pad

    // Fixed resting coordinates of the interior so content never shifts with card overshoot
    readonly property real restX: vert ? (width - p.width) / 2 : (flip ? width - p.width - pad : pad)
    readonly property real restY: vert === "top" ? height - p.height - pad : (vert === "bottom" ? pad : (height - p.height) / 2)

    // Animated card pill geometry (starts as a compact pill at the clock's side and expands outward)
    readonly property real cardStart: p.u * 4
    readonly property real cardSpan: (vert ? p.height : p.width) - cardStart
    readonly property real cardExtent: Math.max(p.u * 2.4, cardStart + cardSpan * expand.value)

    // Background rounded pill fading in simultaneously with expansion
    Rectangle {
        id: cardBg
        x: root.vert ? (parent.width - width) / 2 : (root.flip ? parent.width - width - root.pad : root.pad)
        y: root.vert === "bottom" ? root.pad : (root.vert === "top" ? parent.height - height - root.pad : (parent.height - height) / 2)
        width: root.vert ? p.width : root.cardExtent
        height: root.vert ? root.cardExtent : p.height
        radius: Math.min(p.u * 2, width / 2, height / 2)
        color: p.app.panel
        opacity: root.cardOpacity
        antialiasing: true
    }

    // Fixed-size mask layer: kept live while visible so MultiEffect never samples an unrendered mask
    Item {
        id: cardMask
        anchors.fill: parent
        visible: false
        layer.enabled: root.visible
        layer.smooth: true
        Rectangle {
            x: cardBg.x; y: cardBg.y
            width: cardBg.width; height: cardBg.height
            radius: cardBg.radius
            color: "white"
            antialiasing: true
        }
    }

    // Fixed-size clipped content layer: kept live while visible so icons never snap when
    // animations finish and an offscreen FBO is torn down (freed immediately when hidden)
    Item {
        id: cardClip
        anchors.fill: parent
        layer.enabled: root.visible
        layer.smooth: true
        layer.effect: MultiEffect {
            maskEnabled: true
            maskSource: cardMask
            maskThresholdMin: 0.5
            maskSpreadAtMin: 1.0
            autoPaddingEnabled: false
        }
        Item {
            id: p
            // Fixed at full 1:1 scale at the card's resting position:
            // elements never shrink inwards, they only glide in the dialogue's direction.
            x: root.restX
            y: root.restY
            // where the clock is: -1 left, 1 right; and vertical: 1 below (top card), -1 above (bottom card)
            readonly property int side: root.vert ? 0 : (root.flip ? 1 : -1)
            readonly property int sideY: root.vert === "top" ? 1 : (root.vert === "bottom" ? -1 : 0)
            readonly property real dirX: root.dirX
            readonly property real dirY: root.dirY
            readonly property var app: root.app
            readonly property real u: Kirigami.Units.gridUnit
            readonly property string fam: (!app.cfg.fontFamily || app.cfg.fontFamily === "Google Sans Flex Rounded Medium" || app.cfg.fontFamily === "Google Sans 17pt") ? app.textFontName : app.cfg.fontFamily
            width: Math.round(u * 11.4); height: Math.round(u * (app.shownTabs.length > 1 ? 14.5 : 13.7))
            readonly property int stage: root.stage
            readonly property bool flip: root.flip
            readonly property string vert: root.vert
            readonly property bool single: app.shownTabs.length === 1
            // Direction-aware stagger helpers (leading edge enters first, clock-side edge exits first)
            readonly property bool showBody: (root.vert === "bottom" && !single) ? root.stage >= 3 : root.stage >= 1
            readonly property bool showSplit: (root.vert === "bottom" && !single) ? root.stage >= 4 : root.stage >= 2
            function showNavTab(i) {
                if (root.vert === "bottom") return root.stage >= (i === 1 ? 1 : 2)
                if (root.vert === "top") return root.stage >= (i === 1 ? 3 : 4)
                return root.stage >= 2 + (root.flip ? i : 2 - i)
            }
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
        width: Math.round(p.u * 12); height: Math.round(p.u * 11.6); y: Math.round(p.u * (p.single ? 1.4 : -0.3))
        x: Math.max(-1, Math.min(1, order[tabId] - order[p.tab])) * p.u * 0.5 - p.u * 0.3
        scale: p.tab === tabId ? 1 : 0.94
        opacity: p.tab === tabId ? 1 : 0
        enabled: p.tab === tabId   // a fading page must not take clicks
        visible: opacity > 0
        Behavior on x { M3Anim { token: M3Motion.defaultSpatial } }
        Behavior on opacity { M3Anim { token: M3Motion.defaultEffects } }
        Behavior on scale { M3Anim { token: M3Motion.defaultSpatial } }
    }
    NavBar { id: navBar; p: p; visible: p.app.shownTabs.length > 1; anchors.horizontalCenter: parent.horizontalCenter; y: Math.round(p.u * 11.7) }
    Text {
        visible: p.single
        anchors.horizontalCenter: parent.horizontalCenter
        y: p.u * 0.7
        M3Slide {
            id: headerSlide
            shown: p.showBody
            dirX: p.dirX; dirY: p.dirY
            travel: p.u * 1.4
        }
        opacity: headerSlide.alpha
        transform: Translate { x: headerSlide.xOffset; y: headerSlide.yOffset }
        text: ["Set timer", "Set alarm", "Start stopwatch"][p.tab]
        color: p.app.fgSurface
        font { family: p.fam; pixelSize: p.u * 1.15 }
    }
    // pages glide in the dialogue's direction with spring overslide and zero inward scale
    Item {
    width: p.width; height: p.height
    opacity: body.alpha
    M3Slide {
        id: body
        shown: p.showBody
        dirX: p.dirX; dirY: p.dirY
        travel: p.u * 1.15
    }
    transform: Translate { x: body.xOffset; y: body.yOffset }
    Page { tabId: 2; StopwatchPage { id: swPage; p: p; anchors.fill: parent } }
    Page { tabId: 1; AlarmPage { id: alarmPage; p: p; anchors.fill: parent } }
    Page {
    tabId: 0
    Text { visible: false; anchors.horizontalCenter: parent.horizontalCenter; opacity: 1 - p.k; text: "Set timer"; color: p.app.fgSurface; font { family: p.fam; pixelSize: p.u * 1.1 } }
    Rectangle {
        x: Math.round(p.u); y: Math.round(p.u); width: Math.round(p.u * 10); height: Math.round(p.u * 7.4); radius: p.u * 1.8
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
        id: timerSplit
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
