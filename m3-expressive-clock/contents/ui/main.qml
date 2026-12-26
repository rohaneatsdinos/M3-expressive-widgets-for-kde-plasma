import QtQuick
import "m3"
import QtQuick.Layouts
import QtQuick.Window
import QtMultimedia
import org.kde.plasma.plasma5support as P5
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami
import org.kde.notification

PlasmoidItem {
    id: root
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    preferredRepresentation: fullRepresentation
    readonly property var cfg: Plasmoid.configuration
    property date now: new Date()
    // one setting drives every spring and overshoot in the widget
    Binding { target: M3Motion; property: "bounciness"; value: root.cfg.bounciness / 100 }
    FontLoader { source: Qt.resolvedUrl("../fonts/GoogleSansFlex_9pt-Black.ttf") }
    FontLoader { id: textFont; source: Qt.resolvedUrl("../fonts/GoogleSans_17pt-SemiBold.ttf") }
    readonly property string textFontName: textFont.name || "Google Sans 17pt"

    // Material You tones from the wallpaper (accent colour as fallback)
    Kirigami.ImageColors { id: wall; source: Plasmoid.containment.wallpaperGraphicsObject || null }
    Timer { interval: 5000; repeat: true; running: true; triggeredOnStart: true; onTriggered: if (wall.source) wall.update() }
    // "system" follows the Plasma colour scheme, which kde-material-you-colors also writes
    readonly property string mode: cfg.colorMode
    readonly property color seed: wall.source && wall.highlight.hslSaturation > 0.08 ? wall.highlight : Kirigami.Theme.highlightColor
    // kde-material-you-colors writes the active scheme to kdeglobals
    property var kde: []
    P5.DataSource {
        engine: "executable"
        interval: 3000
        connectedSources: root.mode === "kde-material-you" ? ["for g in View:BackgroundNormal Selection:BackgroundNormal View:ForegroundNormal; do kreadconfig6 --file kdeglobals --group Colors:${g%:*} --key ${g#*:}; done"] : []
        // schemes store colours as "#rrggbb" or "r,g,b"; keep only if all three parse
        onNewData: (src, data) => {
            const c = data.stdout.trim().split("\n").map(l => {
                l = l.trim()
                if (/^#([0-9a-fA-F]{6}|[0-9a-fA-F]{8})$/.test(l)) return l
                const v = l.split(",").map(Number)
                return v.length >= 3 && v.every(n => n >= 0 && n <= 255) ? Qt.rgba(v[0] / 255, v[1] / 255, v[2] / 255, 1) : null
            })
            root.kde = c.every(x => x !== null) ? c : []
        }
    }
    readonly property bool hasKde: mode === "kde-material-you" && kde.length === 3
    readonly property bool dark: cfg.shade === "dark" || (cfg.shade === "auto" && Kirigami.Theme.backgroundColor.hslLightness < 0.5)
    function wtone(s, d, l) { return Qt.hsla(Math.max(0, seed.hslHue), s, dark ? d : l, 1) }
    readonly property color primary: mode === "custom" ? cfg.customAccent : mode === "wallpaper" ? wtone(0.6, 0.76, 0.34) : hasKde ? kde[1] : Kirigami.Theme.highlightColor
    readonly property color surface: mode === "custom" ? cfg.customFace : mode === "wallpaper" ? wtone(0.3, 0.2, 0.92) : hasKde ? kde[0] : Kirigami.Theme.backgroundColor
    readonly property color fgSurface: mode === "custom" ? cfg.customText : mode === "wallpaper" ? wtone(0.2, 0.92, 0.12) : hasKde ? kde[2] : Kirigami.Theme.textColor
    readonly property color fgPrimary: primary.hslLightness > 0.6 ? "#1d1b20" : "#ffffff"
    readonly property color container: Qt.tint(surface, Qt.alpha(primary, 0.28))
    // the dialog sits on the same colour as the clock face; cards are a shade deeper
    readonly property color panel: cfg.tone === "surface" ? surface : container
    readonly property color card: Qt.tint(panel, Qt.alpha(primary, 0.2))
    FrameAnimation { running: root.cfg.motion === "smooth"; onTriggered: root.now = new Date() }

    // timer state lives here so it keeps running while the dialog is closed
    property int total: cfg.timerSeconds
    property real remaining: total
    property real deadline: 0
    property bool active: false
    property bool paused: false
    function start() { total = cfg.timerSeconds; if (!total) return; remaining = total; deadline = Date.now() + total * 1000; active = true; paused = false }
    function togglePause() { if (paused) deadline = Date.now() + remaining * 1000; else remaining = Math.max(0, (deadline - Date.now()) / 1000); paused = !paused }
    function reset() { active = false; paused = false }
    // stopwatch
    property bool swRunning: false
    property real swBase: 0
    property real swStart: 0
    property var laps: []
    function elapsed() { return swBase + (swRunning ? Date.now() - swStart : 0) }
    function swToggle() { if (swRunning) swBase = elapsed(); else swStart = Date.now(); swRunning = !swRunning }
    function swReset() { swRunning = false; swBase = 0; laps = [] }
    function lap() { if (!swRunning) return; const at = elapsed(); laps = laps.concat({ at: at, split: at - (laps.length ? laps[laps.length - 1].at : 0) }) }
    // alarms, saved as JSON
    readonly property var alarms: { try { const a = JSON.parse(cfg.alarms || "[]"); return Array.isArray(a) ? a : [] } catch (e) { return [] } }
    // dialog tabs that are switched on, in bar order (1 alarm, 0 timer, 2 stopwatch)
    readonly property var shownTabs: cfg.dialogEnabled ? [1, 0, 2].filter(t => [cfg.tabTimer, cfg.tabAlarm, cfg.tabStopwatch][t]) : []
    onShownTabsChanged: if (!shownTabs.length) stopRinging()
    property string rang: ""
    function saveAlarms(a) { cfg.alarms = JSON.stringify(a) }
    // Plasma's own alarm tone unless one is chosen
    readonly property string kdeTone: "file:///usr/share/sounds/ocean/stereo/alarm-clock-elapsed.oga"
    property string ringing: ""
    function stopRinging() { ringing = ""; chime.stop(); done.close() }
    Timer { id: silence; interval: 120000; onTriggered: root.stopRinging() }   // gives up after 2 minutes
    function ring(title, tone, times) {
        done.title = title; done.text = times === MediaPlayer.Infinite ? "Alarm" : "Time is up."; done.sendEvent()
        if (ringing && chime.loops === MediaPlayer.Infinite && times !== MediaPlayer.Infinite) return
        ringing = title
        silence.restart()
        chime.stop()
        if (!tone) return
        console.warn("m3clock: ringing", title, tone)
        chime.source = tone; chime.loops = times; chime.play()
    }
    Timer {
        interval: 1000; repeat: true; running: true
        onTriggered: {
            const d = new Date(), key = d.toDateString() + d.getHours() + ":" + d.getMinutes()
            if (key === root.rang || root.shownTabs.indexOf(1) < 0) return
            const due = a => a.on && a.h === d.getHours() && a.m === d.getMinutes() && (!(a.days || []).some(Boolean) || a.days[d.getDay()])
            const a = root.alarms.find(due)
            if (!a) return
            root.rang = key
            root.ring(a.name || "Alarm", a.sound || root.cfg.alarmSound || root.kdeTone, MediaPlayer.Infinite)
            // an alarm with no days picked rings once
            root.saveAlarms(root.alarms.map(x => due(x) && !(x.days || []).some(Boolean) ? Object.assign({}, x, { on: false }) : x))
        }
    }
    Timer {
        interval: 50; repeat: true; running: true
        onTriggered: {
            root.now = new Date()
            if (!root.active || root.paused) return
            root.remaining = Math.max(0, (root.deadline - Date.now()) / 1000)
            if (root.remaining === 0) { root.reset(); root.ring("Timer finished", root.cfg.soundFile || root.kdeTone, 1) }
        }
    }
    Notification { id: done; flags: Notification.Persistent; urgency: Notification.CriticalUrgency; componentName: "plasma_workspace"; eventId: "notification"; title: "Timer finished"; text: "Time is up."; iconName: "chronometer" }
    MediaPlayer { id: chime; audioOutput: AudioOutput { device: devices.defaultAudioOutput }
        onErrorOccurred: (error, text) => {
            console.warn("m3clock: cannot play", source, text)
            const spare = "file:///usr/share/sounds/freedesktop/stereo/alarm-clock-elapsed.oga"
            // system tone first, then the widget's own beep, so an alarm is never silent
            const beep = Qt.resolvedUrl("../sounds/beep.wav").toString(), now = source.toString()
            const next = now === spare ? beep : now === beep ? "" : spare
            if (root.ringing && next) Qt.callLater(() => { chime.source = next; chime.play() })
        }
    }
    MediaDevices { id: devices }

    fullRepresentation: Item {
        id: fullRep
        Layout.preferredWidth: Plasmoid.formFactor === PlasmaCore.Types.Horizontal ? height : implicitWidth
        Layout.preferredHeight: Plasmoid.formFactor === PlasmaCore.Types.Vertical ? width : implicitHeight
        implicitWidth: Kirigami.Units.gridUnit * 14
        implicitHeight: implicitWidth
        ClockFace {
            id: clock
            app: root
            anchors.centerIn: parent
            width: Math.min(parent.width, parent.height)
            height: width
            onXChanged: fullRep.syncInlinePos()
            onYChanged: fullRep.syncInlinePos()
            onWidthChanged: fullRep.syncInlinePos()
            onHeightChanged: fullRep.syncInlinePos()
        }
        readonly property real gap: Kirigami.Units.gridUnit * 0.4   // visual gap from clock edge to resting card edge
        readonly property bool onDesktop: Plasmoid.formFactor === PlasmaCore.Types.Planar
        // extra radius added around the clock box when the background face shape is scaled above 100%
        readonly property real faceExtra: Math.max(0, (clock.faceScaleValue - 1) * clock.width / 2)
        onFaceExtraChanged: {
            if (onDesktop && inline.visible) syncInlinePos()
            if (!onDesktop && popup.visible) popup.syncPos()
        }
        onOnDesktopChanged: syncInlineHost()
        Window.onWindowChanged: syncInlineHost()

        // Host inline dialog directly on the desktop containment while visible so it paints
        // above nearby desktop widgets and icons, yet stays inside the desktop window (never
        // above application windows).
        property var _tracked: []
        function _detachTrackers() {
            for (let i = 0; i < _tracked.length; i++) {
                const it = _tracked[i]
                if (!it) continue
                try {
                    it.xChanged.disconnect(syncInlinePos)
                    it.yChanged.disconnect(syncInlinePos)
                    it.widthChanged.disconnect(syncInlinePos)
                    it.heightChanged.disconnect(syncInlinePos)
                } catch (e) {}
            }
            _tracked = []
        }
        function _attachTrackers(host) {
            _detachTrackers()
            const list = []
            let cur = fullRep
            let depth = 0
            while (cur && cur !== host && depth < 16) {
                try {
                    cur.xChanged.connect(syncInlinePos)
                    cur.yChanged.connect(syncInlinePos)
                    cur.widthChanged.connect(syncInlinePos)
                    cur.heightChanged.connect(syncInlinePos)
                    list.push(cur)
                } catch (e) {}
                cur = cur.parent
                depth++
            }
            _tracked = list
        }
        function _overlayHost() {
            const c = Plasmoid.containment
            if (c && c.parent && typeof c.mapFromItem === "function") return c
            return Window.window ? Window.window.contentItem : fullRep
        }
        function syncInlineHost() {
            if (!inline) return
            if (fullRep.onDesktop && (inline.open || inline.visible)) {
                const host = _overlayHost()
                if (host && inline.parent !== host) {
                    inline.parent = host
                    inline.z = host === fullRep ? 0 : 999
                    if (host !== fullRep) _attachTrackers(host)
                    else _detachTrackers()
                }
                syncInlinePos()
            } else {
                _detachTrackers()
                if (inline.parent !== fullRep) inline.parent = fullRep
                inline.z = 0
                syncInlinePos()
            }
        }
        function syncInlinePos() {
            if (!inline || !clock) return
            const extra = fullRep.faceExtra
            const bx = inline.vert
                ? clock.x + (clock.width - inline.width) / 2
                : inline.flip
                    ? clock.x - extra - inline.width + inline.pad - fullRep.gap
                    : clock.x + clock.width + extra + fullRep.gap - inline.pad
            const by = inline.vert === "top"
                ? clock.y - extra - inline.height + inline.pad - fullRep.gap
                : inline.vert === "bottom"
                    ? clock.y + clock.height + extra + fullRep.gap - inline.pad
                    : clock.y + (clock.height - inline.height) / 2
            const host = inline.parent
            if (host && host !== fullRep && typeof fullRep.mapToItem === "function") {
                const pt = fullRep.mapToItem(host, bx, by)
                inline.x = pt.x
                inline.y = pt.y
            } else {
                inline.x = bx
                inline.y = by
            }
        }
        Component.onCompleted: syncInlineHost()
        Component.onDestruction: {
            _detachTrackers()
            if (inline && inline.parent !== fullRep) {
                inline.z = 0
                inline.parent = fullRep
            }
        }

        // on the desktop the card is drawn inside the desktop layer above other widgets, so windows stay above it
        TimerPanel {
            id: inline
            app: root
            visible: open || animating || progress > 0.002
            // lets the number fields receive the keyboard
            onOpenChanged: {
                Plasmoid.status = open ? PlasmaCore.Types.AcceptingInputStatus : PlasmaCore.Types.PassiveStatus
                if (open) fullRep.syncInlineHost()
            }
            onVisibleChanged: fullRep.syncInlineHost()
            onVertChanged: fullRep.syncInlinePos()
            onFlipChanged: fullRep.syncInlinePos()
            onWidthChanged: fullRep.syncInlinePos()
            onHeightChanged: fullRep.syncInlinePos()
        }
        function place(card, item) {
            const side = root.cfg.dialogSide
            const g = item.mapToGlobal(0, 0)
            const extra = fullRep.faceExtra
            if (side === "top" || side === "bottom") {
                card.vert = side
                card.flip = false
            } else if (side === "auto" && Plasmoid.formFactor === PlasmaCore.Types.Horizontal) {
                // on top/bottom panels, open away from the screen edge instead of sideways over the panel
                card.vert = g.y + item.height / 2 < Screen.virtualY + Screen.height / 2 ? "bottom" : "top"
                card.flip = false
            } else {
                card.vert = ""
                card.flip = side === "left" || (side === "auto" && g.x + clock.width + extra + gap + (card.width - 2 * card.pad) > Screen.virtualX + Screen.width)
            }
        }
        readonly property var tabs: root.shownTabs
        onTabsChanged: if (!tabs.length) { inline.open = false; panel.open = false }
        MouseArea {
            id: hit
            anchors.fill: clock; cursorShape: Qt.PointingHandCursor
            onPressed: clock.press()
            onReleased: clock.release()
            onCanceled: clock.release()
            onClicked: {
                const changed = clock.tap()
                if (root.ringing) root.stopRinging()   // and carry on to open the dialog
                // a shape change leaves the dialog shut
                if (changed) { inline.open = false; panel.open = false; return }
                if (!root.shownTabs.length) return
                // two quick presses open and close; after that the dialog stays out of the way
                if (clock.presses > 2) return
                // "hit" does not wiggle, so the dialog lands in a steady place
                if (!fullRep.onDesktop) { popup.parentPlace = i => fullRep.place(panel, i); return popup.toggle(hit) }
                if (!inline.open) fullRep.place(inline, hit)
                inline.open = !inline.open
            }
        }
        //POPUP
        PlasmaCore.Dialog {
            id: popup
            location: PlasmaCore.Types.Floating
            hideOnWindowDeactivate: false
            backgroundHints: PlasmaCore.Dialog.NoBackground
            property var parentPlace
            property Item anchorItem: null
            function syncPos() {
                if (!anchorItem) return
                const g = anchorItem.mapToGlobal(0, 0), w = panel.width, h = panel.height
                const gap = Kirigami.Units.gridUnit * 0.4, pad = panel.pad, extra = fullRep.faceExtra
                x = panel.vert ? g.x + (anchorItem.width - w) / 2 : panel.flip ? g.x - extra - w + pad - gap : g.x + anchorItem.width + extra + gap - pad
                // keep the popup (including overshoot room) on screen
                x = Math.max(Screen.virtualX, Math.min(x, Screen.virtualX + Screen.width - w))
                const top = panel.vert === "top" ? g.y - extra - h + pad - gap : panel.vert === "bottom" ? g.y + anchorItem.height + extra + gap - pad : g.y + (anchorItem.height - h) / 2
                y = Math.max(Screen.virtualY, Math.min(top, Screen.virtualY + Screen.height - h))
            }
            function toggle(item) {
                if (visible && panel.open) { panel.open = false; return }
                anchorItem = item
                popup.parentPlace(item)
                syncPos()
                visible = true
                panel.open = true
            }
            mainItem: TimerPanel { id: panel; app: root; onClosed: popup.visible = false }
        }
        //END
    }
}
