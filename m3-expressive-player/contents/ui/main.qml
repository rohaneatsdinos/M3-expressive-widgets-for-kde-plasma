import QtQuick
import QtQuick.Effects
import QtQml.Models
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.private.mpris as Mpris
import org.kde.kirigami as Kirigami
import QtQuick.Layouts
import "layout.js" as L
import "m3"

PlasmoidItem {
    id: root
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    preferredRepresentation: Plasmoid.formFactor === PlasmaCore.Types.Planar ? fullRepresentation : compactRepresentation
    readonly property var cfg: Plasmoid.configuration
    FontLoader { id: flex; source: Qt.resolvedUrl("../fonts/GoogleSansFlex.ttf") }
    readonly property string fontName: cfg.fontFamily || (flex.status === FontLoader.Ready ? flex.name : Kirigami.Theme.defaultFont.family)
    readonly property real rond: cfg.roundedFont ? 100 : 0 // the font's ROND axis
    readonly property real bounceAmt: Math.max(0, Math.min(1, cfg.bounciness / 100))

    property string activePlayerName: ""
    Component.onCompleted: activePlayerName = cfg.lastPlayer || ""

    Mpris.Mpris2Model { id: mpris }
    Instantiator {
        id: players
        model: mpris
        delegate: QtObject {
            id: entry
            required property var model
            required property int index
            readonly property bool real: !model.isMultiplexer
            readonly property string name: model.identity ?? ""
            readonly property string kind: /kdeconnect|phone|android/i.test(name + " " + (model.desktopEntry ?? "") + " " + (model.iconName ?? "")) ? "phone" : "screen"
            readonly property bool active: model.playbackStatus === Mpris.PlaybackStatus.Playing
            property double stoppedAt: 0
            onActiveChanged: {
                // a short gap between two tracks is not a fresh start
                if (!active) stoppedAt = Date.now()
                else if (Date.now() - stoppedAt > 3000) root.releasePin(entry)
                Qt.callLater(root.choosePlayer)
            }
        }
        onObjectAdded: (index, object) => {
            if (object.active) root.releasePin(object)
            Qt.callLater(root.choosePlayer)
        }
        onObjectRemoved: Qt.callLater(root.choosePlayer)
    }
    function playerList() {
        const list = []
        for (let i = 0; i < players.count; i++) {
            const p = players.objectAt(i)
            // Store plain snapshots so root.sources never holds dangling destroyed delegates
            if (p && p.real) list.push({ index: p.index, name: p.name, kind: p.kind, active: p.active })
        }
        return list
    }
    property var sources: []
    // the player picked by hand; kept until another one starts playing or it closes
    property QtObject pinned: null
    function releasePin(starter) {
        // the multiplexer only mirrors another player, so it never counts
        if (starter.real && pinned && pinned !== starter) pinned = null
    }
    function pin(modelIndex) {
        for (let i = 0; i < players.count; i++) {
            const p = players.objectAt(i)
            if (p && p.index === modelIndex) { pinned = p; return }
        }
    }
    function choosePlayer() {
        const list = playerList()
        const playing = list.filter(p => p.active)
        const target = activePlayerName || cfg.lastPlayer
        const last = p => p.name === target
        sources = list
        const chosen = pinned ? list.find(p => p.index === pinned.index) : null
        const pick = chosen || playing.find(last) || playing[0] || list.find(last) || list[0]
        mpris.currentIndex = pick ? pick.index : 0
        // Keep automatic switches in memory; only persist cfg.lastPlayer on explicit user switch
        if (pick && pick.active) activePlayerName = pick.name
    }
    readonly property var player: mpris.currentPlayer
    readonly property bool playing: player?.playbackStatus === Mpris.PlaybackStatus.Playing
    property int asked: -1
    readonly property bool shownPlaying: asked < 0 ? playing : asked === 1
    onPlayingChanged: { asked = -1; player?.updatePosition() }
    onPlayerChanged: player?.updatePosition()
    Timer { id: unask; interval: 1500; onTriggered: root.asked = -1 }
    readonly property string art: player?.artUrl ?? ""

    compactRepresentation: Item {
        Layout.minimumWidth: Kirigami.Units.iconSizes.smallMedium
        Layout.minimumHeight: Kirigami.Units.iconSizes.smallMedium
        Glyph {
            anchors.centerIn: parent
            width: Math.min(parent.width, parent.height) * 0.8
            height: width
            kind: root.playing ? "pause" : "note"
            color: Kirigami.Theme.textColor
        }
        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: root.expanded = !root.expanded
        }
    }

    fullRepresentation: Item {
        id: full
        Layout.minimumWidth: 80; Layout.minimumHeight: 44
        Layout.preferredWidth: 340; Layout.preferredHeight: 300
        readonly property int style: root.cfg.style
        // Shape style has only the ring (on or off). Elsewhere: -1 wavy bar, 5 around the cover.
        readonly property bool ringOn: root.cfg.showProgress && (style === 0 || root.cfg.progressStyle === 5)
        // MPRIS has no live flag: Chromium sends the largest int64 as the length of a stream, VLC sends -1
        readonly property bool isLive: root.player?.length >= Math.pow(2, 62) || root.player?.length < 0
        readonly property real played: isLive ? 1 : root.player?.length > 0 ? Math.max(0, Math.min(1, root.player.position / root.player.length)) : 0
        readonly property bool lyricsShown: root.cfg.enableLyrics && root.cfg.lyricsOn
        readonly property real radius: style === 1 ? Math.min(width / 2, height / 2, 60) : style === 2 ? 40 * Math.min(width / 400, height / 360) * root.cfg.boxCorner / 100 : 0
        // unknown values (shapes no longer bundled) and unusable images fall back to the default
        function pickShape(name, allowed, fallback) {
            return allowed.indexOf(name) >= 0 ? name : fallback
        }
        readonly property string coverShape: pickShape(root.cfg.artShape, ["none", "circle", "cookie-4-sided"], "cookie-7-sided")
        readonly property string playShape: pickShape(root.cfg.playShape,
            ["none", "circle", "cookie-4-sided"].concat(playProbe.status === Image.Ready ? ["custom"] : []), "cookie-12-sided")
        Image { id: playProbe; visible: false; asynchronous: true; source: full.style === 0 && root.cfg.playShape === "custom" ? root.cfg.playImage : "" }
        property string pressed: ""
        property bool holding: false
        function press(key, down) {
            holding = down
            if (down) { pressed = key; minPress.restart() }
            else if (!minPress.running) pressed = ""
        }
        // even a quick click stays down long enough for the spring to open fully
        Timer { id: minPress; interval: 180; onTriggered: if (!full.holding) full.pressed = "" }

        // Fast for lyrics, slow while paused: MPRIS never announces position changes by itself
        Timer {
            interval: !root.playing ? 2000 : full.lyricsShown && !!lyrSpot.r && lyrSpot.visible ? 150 : 500
            repeat: true
            triggeredOnStart: true
            running: !!root.player && full.visible
            onTriggered: root.player?.updatePosition()
        }

        // one page per media player: match by model index so duplicate identities don't collide
        readonly property int page: {
            const idx = root.sources.findIndex(p => p.index === mpris.currentIndex)
            return idx >= 0 ? idx : 0
        }
        readonly property var dot: L.dots(card.width, radius, root.sources.length, card.height)
        readonly property bool showDots: style !== 0 && root.sources.length > 1 && card.height >= 92
        // first of the dots on show; the current one stays in the middle where it can
        readonly property int firstDot: Math.max(0, Math.min(page - Math.floor(dot.max / 2), root.sources.length - dot.max))
        property int targetPlayerIndex: -1
        property string targetPlayerName: ""
        property int direction: 1
        property real wheelSum: 0
        property bool swiped: false // this touchpad gesture has already turned a page
        Timer { id: wheelIdle; interval: 250; onTriggered: { full.wheelSum = 0; full.swiped = false } }
        function turnPage(d) {
            const next = page + d
            if (next < 0 || next >= root.sources.length) { direction = d; bounce.restart() }
            else goTo(next)
        }
        // slides forward to a later page, backwards to an earlier one
        function goTo(next) {
            if (swap.running || next === page || next < 0 || next >= root.sources.length) return
            const p = root.sources[next]
            if (!p) return
            direction = next > page ? 1 : -1
            targetPlayerIndex = p.index
            targetPlayerName = p.name
            swap.restart()
        }
        // concentric with the card: card radius minus padding
        readonly property real inner: Math.max(10, radius - (rects.pad ?? 8))
        readonly property var keys: (root.cfg.reverseSkip ? ["next", "play", "prev"] : ["prev", "play", "next"]).filter(k => root.cfg["show" + k[0].toUpperCase() + k.slice(1)])
        readonly property var rects: L.lay({ W: card.width, H: card.height, dots: showDots ? dot : null, style: style, radius: radius, keys: keys, pressed: pressed, lyrics: lyricsShown, toggle: root.cfg.enableLyrics, boxy: coverShape === "none", cover: style === 0 || root.cfg.showCover, progress: root.cfg.showProgress && !ringOn, ring: ringOn, source: root.cfg.showSource && !!root.player })

        // colours: 0 system, 1 wallpaper, 2 song cover, 3 custom
        readonly property int mode: root.cfg.colorSource
        readonly property var wallItem: Plasmoid.containment?.wallpaperGraphicsObject ?? null
        readonly property string wallImagePath: {
            const img = wallItem?.configuration?.Image
            if (typeof img !== "string" || !img.length) return ""
            if (/^file:\/\//i.test(img)) return img
            if (img.startsWith("/") && /\.(png|jpe?g|webp|bmp)$/i.test(img)) {
                return "file://" + img.replace(/#/g, "%23").replace(/\?/g, "%3F")
            }
            return ""
        }
        Item { // small non-zero offscreen containers so Qt Quick always produces valid textures
            width: 64; height: 64; opacity: 0; enabled: false
            Image {
                id: swatch; anchors.fill: parent; sourceSize.width: 64; asynchronous: true; cache: false
                source: full.mode === 2 ? root.art : ""
                onStatusChanged: if (status === Image.Ready && full.mode === 2) Qt.callLater(cover.update)
            }
            Image {
                id: wallSwatch; anchors.fill: parent; sourceSize.width: 64; asynchronous: true; cache: false
                source: full.mode === 1 ? full.wallImagePath : ""
                onStatusChanged: if (status === Image.Ready && full.mode === 1) Qt.callLater(wall.update)
            }
        }
        Kirigami.ImageColors { id: cover; source: full.mode === 2 && swatch.status === Image.Ready ? swatch : "multimedia-player" }
        Connections { // coalesce wallpaper change bursts before resampling
            target: full.wallItem ?? null; ignoreUnknownSignals: true
            function onAccentColorChanged() { if (full.mode === 1 && !full.wallImagePath) wallDebounce.restart() }
            function onRepaintNeeded() { if (full.mode === 1 && !full.wallImagePath) wallDebounce.restart() }
        }
        readonly property bool canSampleWallItem: full.mode === 1 && full.visible && !full.wallImagePath && !!full.wallItem && full.wallItem.width > 0 && full.wallItem.height > 0
        Kirigami.ImageColors {
            id: wall
            source: full.mode === 1 && full.wallImagePath && wallSwatch.status === Image.Ready ? wallSwatch
                : full.canSampleWallItem ? full.wallItem
                : "preferences-desktop-wallpaper"
        }
        // Delay initial live grab and throttle animated/shader wallpapers to protect plasmashell
        Timer { id: wallDebounce; interval: 2500; onTriggered: if (full.canSampleWallItem) wall.update() }
        Timer { interval: 1500; running: full.mode === 1; onTriggered: if (full.canSampleWallItem) wall.update() }
        Timer { interval: 60000; repeat: true; running: full.canSampleWallItem; onTriggered: wall.update() }
        readonly property color seed: {
            const first = mode === 2 ? cover.dominant : wall.highlight, second = mode === 2 ? cover.highlight : wall.dominant
            if (first && first.hslSaturation > 0.15) return first
            if (second && second.hslSaturation > 0.15) return second
            return first ?? Kirigami.Theme.highlightColor // a grey picture gives a grey widget
        }
        readonly property bool night: Kirigami.Theme.backgroundColor.hslLightness < 0.5
        function tone(s, d, l) { return Qt.hsla(Math.max(0, seed.hslHue), s * Math.min(1, seed.hslSaturation * 2.5), night ? d : l, 1) }
        function luminance(c) {
            const f = v => v <= 0.04045 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4)
            return 0.2126 * f(c.r) + 0.7152 * f(c.g) + 0.0722 * f(c.b)
        }
        // dark or light version of the same hue, whichever reads better on c
        function on(c) {
            const hue = Math.max(0, c.hslHue), sat = c.hslSaturation
            const dark = Qt.hsla(hue, Math.min(sat, 0.6), 0.12, 1), light = Qt.hsla(hue, Math.min(sat, 0.3), 0.97, 1)
            const l = luminance(c)
            return (l + 0.05) / (luminance(dark) + 0.05) > (luminance(light) + 0.05) / (l + 0.05) ? dark : light
        }
        readonly property bool seeded: mode === 1 || mode === 2
        property color accent: mode === 3 ? root.cfg.customAccent : seeded ? tone(0.6, 0.76, 0.34) : Kirigami.Theme.highlightColor
        property color bg: mode === 3 ? root.cfg.customBg : Qt.tint(seeded ? tone(0.3, 0.2, 0.92) : Kirigami.Theme.backgroundColor, Qt.alpha(accent, 0.28))
        Behavior on bg { ColorAnimation { duration: M3Motion.slowEffects.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: M3Motion.slowEffects.curve } }
        Behavior on accent { ColorAnimation { duration: M3Motion.slowEffects.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: M3Motion.slowEffects.curve } }
        readonly property color fg: on(bg)
        readonly property color onAccent: on(accent)
        readonly property color chip: Qt.tint(bg, Qt.alpha(accent, 0.18))
        // tonal transport keys: quiet skips, a stronger play, both lighting up under the pointer
        readonly property color keyFg: Qt.tint(accent, Qt.alpha(fg, 0.55))
        readonly property color sideKey: Qt.tint(bg, Qt.alpha(accent, 0.22))
        readonly property color playKey: Qt.tint(bg, Qt.alpha(accent, 0.42))

        Item {
            id: card
            anchors.fill: parent

            Rectangle {
                visible: full.style !== 0
                anchors.fill: parent; radius: full.radius
                color: Qt.alpha(full.bg, root.cfg.bgOpacity / 100)
                Behavior on radius { NumberAnimation { duration: M3Motion.defaultSpatial.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: M3Motion.defaultSpatial.curve } }
            }

            WheelHandler {
                acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                onWheel: e => {
                    if (root.sources.length < 2) return
                    const q = full.rects.lyrics // the lyrics panel keeps the wheel to itself
                    if (q && e.x >= q[0] && e.x <= q[0] + q[2] && e.y >= q[1] && e.y <= q[1] + q[3]) return
                    const step = Math.abs(e.angleDelta.x) > Math.abs(e.angleDelta.y) ? e.angleDelta.x : e.angleDelta.y
                    const touch = e.pixelDelta.x !== 0 || e.pixelDelta.y !== 0 || Math.abs(step) < 120
                    wheelIdle.restart() // momentum keeps the gesture alive
                    if (swap.running || (touch && full.swiped)) return
                    full.wheelSum += step
                    if (Math.abs(full.wheelSum) >= 120) {
                        full.turnPage(full.wheelSum < 0 ? 1 : -1)
                        full.wheelSum = 0
                        full.swiped = touch
                    }
                }
            }
            SequentialAnimation {
                id: swap
                ParallelAnimation {
                    NumberAnimation { target: pageItem; property: "x"; to: -full.direction * 48; duration: M3Motion.fastEffects.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: M3Motion.fastEffects.curve }
                    NumberAnimation { target: pageItem; property: "opacity"; to: 0; duration: M3Motion.fastEffects.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: M3Motion.fastEffects.curve }
                }
                ScriptAction {
                    script: {
                        const p = root.sources.find(s => s.index === full.targetPlayerIndex)
                            || root.sources.find(s => s.name === full.targetPlayerName)
                        if (p) {
                            mpris.currentIndex = p.index
                            root.activePlayerName = p.name
                            root.cfg.lastPlayer = p.name
                            root.pin(p.index)
                        }
                        pageItem.x = full.direction * 64
                    }
                }
                ParallelAnimation {
                    NumberAnimation { target: pageItem; property: "x"; to: 0; duration: M3Motion.defaultSpatial.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: M3Motion.defaultSpatial.curve }
                    NumberAnimation { target: pageItem; property: "opacity"; to: 1; duration: M3Motion.defaultEffects.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: M3Motion.defaultEffects.curve }
                }
            }
            SequentialAnimation {   // rubber band at the first and last page
                id: bounce
                NumberAnimation { target: pageItem; property: "x"; to: -full.direction * 14; duration: M3Motion.fastEffects.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: M3Motion.fastEffects.curve }
                NumberAnimation { target: pageItem; property: "x"; to: 0; duration: M3Motion.fastSpatial.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: M3Motion.fastSpatial.curve }
            }
            Item {   // nothing, mid-animation included, is drawn outside the card outline
                id: stage
                anchors.fill: parent
                layer.enabled: full.style !== 0 && (swap.running || bounce.running) // offscreen pass only while moving
                layer.effect: MultiEffect { maskEnabled: true; maskSource: outline; maskThresholdMin: 0.5; maskSpreadAtMin: 1 }
            Item {
                id: pageItem
                width: parent.width; height: parent.height
            Spot {
                // on top of everything, except where the layout puts buttons on the cover itself
                readonly property bool buttonsOnCover: {
                    const a = full.rects.art
                    return !!a && ["prev", "play", "next", "toggle", "chip"].some(k => {
                        const b = full.rects[k]
                        return !!b && b[0] < a[0] + a[2] && a[0] < b[0] + b[2] && b[1] < a[1] + a[3] && a[1] < b[1] + b[3]
                    })
                }
                z: buttonsOnCover ? 9 : 12
                bounciness: root.bounceAmt
                r: full.rects.art ?? null
                Item {
                    id: artBox
                    anchors.centerIn: parent; width: Math.min(parent.width, parent.height); height: width
                    M3Spring { id: bump; bounciness: root.bounceAmt; token: "fastSpatial"; target: 1; value: 1 }
                    scale: Math.min(1.04, bump.value) * coverTap.squashScale
                    TapSpin { id: coverTap; shape: full.coverShape; held: coverMouse.pressed; bounciness: root.bounceAmt }
                    Connections { target: root; function onArtChanged() { bump.value = 0.92; bump.start() } }
                    property real turn: 0
                    property real speed: root.cfg.spin && root.playing && full.coverShape !== "none" ? 18 : 0 // degrees a second
                    Behavior on speed { NumberAnimation { duration: 600; easing.type: Easing.InOutSine } }
                    FrameAnimation {
                        running: artBox.speed > 0 && artBox.visible && full.visible && artBox.width > 0
                        onTriggered: artBox.turn = (artBox.turn + artBox.speed * Math.min(frameTime, 1 / 30)) % 360
                    }
                    readonly property real line: Math.max(3, Math.min(8, width * 0.025))
                    readonly property real ringPad: full.ringOn ? Math.min(line * 2.4, Math.max(0, width / 2 - 1)) : 0
                    Ring {
                        anchors.fill: parent; visible: full.ringOn && artBox.width > 0
                        name: full.coverShape; color: full.accent; thickness: artBox.line
                        corner: Math.min(0.5, full.inner / Math.max(1, width))
                        turn: full.coverShape === "none" ? 0 : artBox.turn + coverTap.angle; progress: full.ringOn ? full.played : 0
                    }
                    Item {
                        id: coverBox
                        anchors.fill: parent; anchors.margins: artBox.ringPad
                        readonly property bool maskActive: width > 0 && height > 0 && full.visible
                        Item {
                            id: src
                            anchors.fill: parent
                            visible: false
                            layer.enabled: coverBox.maskActive
                            layer.smooth: true
                            clip: true
                            Rectangle { anchors.fill: parent; color: full.chip }
                            Image {
                                id: picture
                                anchors.fill: parent
                                source: root.art
                                fillMode: Image.PreserveAspectCrop
                                asynchronous: true
                                cache: true
                                sourceSize: Qt.size(512, 512)
                                smooth: true
                            }
                            Glyph {
                                kind: "note"; color: full.fg
                                anchors.centerIn: parent; width: parent.width * 0.4; height: width
                                visible: picture.status !== Image.Ready
                            }
                        }
                        Loader {
                            id: masked
                            anchors.fill: parent
                            readonly property string shape: full.coverShape
                            // rebuilt on every change: a new path does not reach an existing hidden mask layer
                            onShapeChanged: { active = false; Qt.callLater(() => masked.active = true) }
                            sourceComponent: Item {
                                Item {
                                    id: mask
                                    anchors.fill: parent
                                    visible: false
                                    layer.enabled: coverBox.maskActive
                                    layer.smooth: true
                                    ShapeItem {
                                        anchors.fill: parent
                                        visible: full.coverShape !== "none"
                                        name: full.coverShape
                                        color: "white"
                                        rotation: artBox.turn + coverTap.angle
                                    }
                                    Rectangle { // no shape: corners follow the widget's
                                        anchors.fill: parent
                                        visible: full.coverShape === "none"
                                        radius: Math.max(0, Math.min(width / 2, full.inner - artBox.ringPad))
                                    }
                                }
                                MultiEffect {
                                    anchors.fill: parent
                                    visible: coverBox.maskActive
                                    autoPaddingEnabled: false
                                    source: src
                                    maskEnabled: true
                                    maskSource: mask
                                    maskThresholdMin: 0.5
                                    maskSpreadAtMin: 1
                                }
                            }
                        }
                        MouseArea {
                            id: coverMouse
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: coverTap.tap()
                        }
                    }
                }
            }

            Spot {
                id: titleSpot
                bounciness: root.bounceAmt
                r: root.cfg.showText ? full.rects.title ?? null : null
                clip: true
                z: 11 // glides over the cover, not behind it
                Item {
                    id: names
                    width: parent.width; height: parent.height
                    // what the layout is heading for
                    readonly property real endW: titleSpot.last[2]
                    readonly property real endH: titleSpot.last[3]
                    readonly property bool centred: !!full.rects.under // under the cover
                    readonly property bool one: !centred && (endH < 30 || (endH < 60 && endW >= 240))
                    readonly property real big: one ? Math.max(12, Math.min(24, endH * (endH < 30 ? 0.7 : 0.52)))
                        : Math.max(endH < 40 ? 12 : 16, Math.min(42, endH * 0.4, endW / 9))
                    readonly property real small: one ? big * 0.85 : Math.max(11, big * 0.72)
                    readonly property string song: root.player?.track || "Nothing playing"
                    readonly property string singer: root.player?.artist ?? ""
                    // how far along each change is: alignment, column to row, and the two sizes
                    M3Spring { id: mid; token: "smooth"; target: names.centred ? 1 : 0; immediate: !titleSpot.live }
                    M3Spring { id: row; token: "smooth"; target: names.one ? 1 : 0; immediate: !titleSpot.live }
                    M3Spring { id: bigNow; token: "smooth"; target: names.big; epsilon: 0.05; immediate: !titleSpot.live }
                    M3Spring { id: smallNow; token: "smooth"; target: names.small; epsilon: 0.05; immediate: !titleSpot.live }
                    property real shift: 0
                    transform: Translate { x: names.shift }
                    NumberAnimation { id: slideIn; target: names; property: "shift"; from: 30; to: 0; duration: M3Motion.defaultSpatial.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: M3Motion.defaultSpatial.curve }
                    Connections { target: root.player ?? null; function onTrackChanged() { slideIn.restart() } }

                    function mix(a, b, t) { return a + (b - a) * t }
                    // Text is laid out once at its final size and scaled on the way, so it never rewraps
                    readonly property real songK: bigNow.value / Math.max(1, big)
                    readonly property real singerK: smallNow.value / Math.max(1, small)
                    readonly property real songW: songText.width * songK
                    readonly property real singerW: singerText.width * singerK
                    readonly property real songH: songText.height * songK
                    readonly property real singerH: singer ? singerText.height * singerK : 0
                    readonly property real stackTop: (height - songH - singerH) / 2
                    readonly property real rowTop: (height - songH) / 2

                    Text {
                        id: songText
                        transformOrigin: Item.TopLeft; scale: names.songK
                        width: Math.min(implicitWidth, names.one && names.singer ? names.endW * 0.65 : names.endW)
                        x: names.mix((names.width - names.songW) / 2 * mid.value, 0, row.value)
                        y: names.mix(names.stackTop, names.rowTop, row.value)
                        elide: Text.ElideRight; color: full.fg; font.family: root.fontName; font.pixelSize: names.big; font.weight: Font.DemiBold; font.variableAxes: ({ "ROND": root.rond, "wght": 650, "opsz": names.big }); text: names.song
                    }
                    Text {
                        id: singerText
                        transformOrigin: Item.TopLeft; scale: names.singerK
                        width: Math.min(implicitWidth, names.one ? Math.max(0, names.endW - songText.width - 8) : names.endW)
                        x: names.mix((names.width - names.singerW) / 2 * mid.value, names.songW + 8, row.value)
                        // in one line the two share a baseline
                        y: names.mix(names.stackTop + names.songH, names.rowTop + songText.baselineOffset * names.songK - baselineOffset * names.singerK, row.value)
                        elide: Text.ElideRight; color: full.fg; opacity: 0.75; font.family: root.fontName; font.pixelSize: names.small; font.variableAxes: ({ "ROND": root.rond, "wght": 420, "opsz": names.small }); text: names.singer
                    }
                }
            }

            Spot {
                z: 10
                bounciness: root.bounceAmt
                r: root.cfg.showSource && root.player ? full.rects.chip ?? null : null
                Btn {
                    anchors.fill: parent
                    bounciness: root.bounceAmt
                    interactive: root.sources.length > 1
                    icon: root.sources[full.page]?.kind ?? "screen"; label: root.player?.identity ?? ""; family: root.fontName; rond: root.rond
                    bg: full.chip; fg: full.fg
                    onClicked: if (root.sources.length > 1) full.goTo((full.page + 1) % root.sources.length)
                }
            }
            Spot {
                z: 10
                bounciness: root.bounceAmt
                r: root.cfg.enableLyrics ? full.rects.toggle ?? null : null
                motion: "press" // moves in step with the transport keys
                Btn {
                    anchors.fill: parent
                    bounciness: root.bounceAmt
                    motion: "press"
                    steady: true
                    held: full.pressed === "toggle"
                    // round when off, squared while the lyrics are on, squarer still when pressed
                    readonly property real side: Math.min(width, height)
                    leftR: side * (active ? 0.18 : full.lyricsShown ? 0.32 : 0.5)
                    rightR: leftR
                    onDownChanged: full.press("toggle", down)
                    icon: "lyrics"
                    bg: full.lyricsShown ? full.accent : full.chip; fg: full.lyricsShown ? full.onAccent : full.fg
                    onClicked: root.cfg.lyricsOn = !root.cfg.lyricsOn
                }
            }

            Spot {
                bounciness: root.bounceAmt
                r: full.rects.prog ?? null
                // in place of the slider on a live stream (box and pill; shape shows a full ring)
                Row {
                    visible: full.isLive
                    anchors.centerIn: parent; spacing: 6
                    rotation: full.rects.vprog ? -90 : 0
                    Rectangle { width: 8; height: 8; radius: 4; color: "#e53935"; anchors.verticalCenter: parent.verticalCenter }
                    Text {
                        text: "LIVE"; color: full.fg
                        font.family: root.fontName; font.pixelSize: 11; font.variableAxes: ({ "ROND": root.rond, "wght": 700, "opsz": 11 })
                        anchors.verticalCenter: parent.verticalCenter
                    }
                }
                Wave {
                    visible: !full.isLive
                    anchors.fill: parent; color: full.accent; vertical: !!full.rects.vprog
                    look: root.cfg.progressStyle > 0 && root.cfg.progressStyle < 5 ? root.cfg.progressStyle : 0
                    handle: root.cfg.handleShape; playing: root.playing
                    handleImage: root.cfg.handleImage; handleAngle: root.cfg.handleAngle
                    interactive: !!root.player?.canSeek
                    progress: full.played
                    track: root.player?.track ?? ""
                    onSeek: f => {
                        if (!root.player?.canSeek) return
                        root.player.position = f * root.player.length
                        confirmSeek.restart()
                    }
                    // ask again once the player has had time to move
                    Timer { id: confirmSeek; interval: 300; onTriggered: root.player?.updatePosition() }
                }
            }

            Repeater {
                model: ["prev", "play", "next"]
                Spot {
                    id: spot
                    required property string modelData
                    readonly property bool isPlay: modelData === "play"
                    readonly property bool canAct: {
                        if (!root.player) return false
                        if (isPlay) return !!(root.shownPlaying ? (root.player.canPause ?? root.player.canControl) : (root.player.canPlay ?? root.player.canControl))
                        if (modelData === "prev") return !!(root.player.canGoPrevious ?? root.player.canControl)
                        return !!(root.player.canGoNext ?? root.player.canControl)
                    }
                    z: 10
                    motion: "press"
                    bounciness: root.bounceAmt
                    r: full.rects[modelData] ?? null
                    Btn {
                        anchors.fill: parent
                        bounciness: root.bounceAmt
                        motion: "press"
                        glyphScale: 0.42
                        // the two skips stand back to back, each round on its outer side
                        arch: full.style !== 0 || spot.isPlay ? 0
                            : spot.modelData === (root.cfg.reverseSkip ? "next" : "prev") ? -1 : 1
                        interactive: spot.canAct
                        steady: true
                        opacity: spot.canAct ? 1 : 0.45
                        // over the cover art (Shape style) the keys stay solid accent
                        readonly property bool tonal: full.style !== 0 && !shape
                        readonly property color base: !tonal ? full.accent : spot.isPlay ? full.playKey : full.sideKey
                        shape: spot.isPlay && full.style === 0 && full.playShape !== "none" ? full.playShape : ""
                        mask: root.cfg.playImage
                        bg: base; fg: tonal ? full.keyFg : full.onAccent
                        hoverBg: Qt.tint(base, Qt.alpha(fg, 0.07))
                        pressBg: Qt.tint(base, Qt.alpha(fg, 0.18))
                        held: full.pressed === spot.modelData
                        upright: !!full.rects.round ? false : !!full.rects.column
                        icon: spot.isPlay ? (root.shownPlaying ? "pause" : "play") : spot.modelData
                        // round at rest; play squares off a little while playing, any key more when pressed
                        readonly property real side: Math.min(width, height)
                        leftR: side * (active ? 0.18 : spot.isPlay && root.shownPlaying ? 0.32 : 0.5)
                        rightR: leftR
                        onDownChanged: full.press(spot.modelData, down)
                        onClicked: {
                            if (!root.player || !spot.canAct) return
                            if (spot.isPlay) { root.asked = root.shownPlaying ? 0 : 1; unask.restart(); root.player.PlayPause() }
                            else if (spot.modelData === "prev") root.player.Previous()
                            else root.player.Next()
                        }
                    }
                }
            }

            Spot {
                id: lyrSpot
                bounciness: root.bounceAmt
                r: full.rects.lyrics ?? null
                Rectangle {
                    anchors.fill: parent; clip: true
                    radius: Math.min(height / 2, full.inner)
                    color: full.style === 0 ? "transparent" : full.chip
                    Lyrics {
                        anchors.fill: parent
                        active: !!lyrSpot.r || lyrSpot.visible // stays until the panel has faded out
                        title: root.player?.track ?? ""; artist: root.player?.artist ?? ""
                        position: (root.player?.position ?? 0) / 1000 + root.cfg.lyricsOffset
                        duration: (root.player?.length ?? 0) / 1000000
                        color: full.fg; family: root.fontName; rond: root.rond
                        onSeek: ms => {
                            if (!root.player?.canSeek) return
                            root.player.position = Math.max(0, ms - root.cfg.lyricsOffset) * 1000
                            root.player.updatePosition()
                        }
                    }
                }
            }
            }
            }
            Item {
                id: outline
                anchors.fill: parent; visible: false
                layer.enabled: full.style !== 0 && (swap.running || bounce.running)
                layer.smooth: true
                Rectangle {
                    anchors.fill: parent; radius: full.radius
                    Behavior on radius { NumberAnimation { duration: M3Motion.defaultSpatial.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: M3Motion.defaultSpatial.curve } }
                }
            }
            Rectangle {
                visible: full.showDots
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom; anchors.bottomMargin: full.dot.bottom
                width: dotRow.width + 4 * full.dot.pad; height: full.dot.h; radius: height / 2
                color: "transparent"
                Row {
                    id: dotRow
                    anchors.centerIn: parent; height: full.dot.size; spacing: full.dot.gap
                    Repeater {
                        model: root.sources.length
                        Rectangle {
                            required property int index
                            readonly property int slot: index - full.firstDot
                            width: slot >= 0 && slot < full.dot.max ? full.dot.size : full.dot.edge && (slot === -1 || slot === full.dot.max) ? full.dot.small : 0
                            height: width; radius: width / 2; visible: width > 0.1
                            y: (dotRow.height - height) / 2
                            color: full.fg; opacity: index === full.page ? 1 : 0.45
                            Behavior on width { NumberAnimation { duration: M3Motion.defaultEffects.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: M3Motion.defaultEffects.curve } }
                            Behavior on opacity { NumberAnimation { duration: M3Motion.defaultEffects.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: M3Motion.defaultEffects.curve } }
                        }
                    }
                }
            }
        }
    }
}
