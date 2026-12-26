import QtQuick
import QtQuick.Effects
import QtQuick.Window
import "m3"
import "shapes.js" as Shapes

Item {
    id: f
    property var app
    readonly property var cfg: app.cfg
    readonly property real r: width / 2
    readonly property real dpr: Math.max(1, Window.window ? Window.window.devicePixelRatio : Screen.devicePixelRatio)
    readonly property bool filled: cfg.tone === "filled"
    readonly property bool clearBg: cfg.tone === "transparent"
    readonly property color bg: clearBg ? "transparent" : filled ? app.primary : cfg.tone === "container" ? app.container : app.surface
    readonly property string design: cfg.face === "flower" ? "sticks" : cfg.face
    readonly property bool scallop: cfg.shape === "cookie" && ["numeral", "sticks"].indexOf(design) < 0
    // keeps the design inside the edge of each shape
    readonly property real fit: Shapes.fit[cfg.shape] || 1
    readonly property real numeralScale: (cfg.numeralSize || 100) / 100
    function pick(v, auto) { return v === "auto" ? auto : v }
    function toImageUrl(p) {
        if (!p) return ""
        const s = String(p).trim()
        if (!s) return ""
        if (/^(file|qrc|https?|data):/i.test(s)) return s
        if (s.startsWith("/")) return "file://" + s.split("/").map(encodeURIComponent).join("/")
        return s
    }
    function isSvg(p) {
        const s = String(p || "")
        return /\.svgz?([?#].*)?$/i.test(s) || /^data:image\/svg\+xml/i.test(s)
    }
    readonly property string hourStyleResolved: pick(cfg.hourStyle, "pill")
    readonly property string minuteStyleResolved: pick(cfg.minuteStyle, scallop ? "pill" : "line")
    readonly property string secondStyleResolved: pick(cfg.secondStyle, scallop ? "dot" : "line")
    readonly property bool hasImageHand: (hourStyleResolved === "image" && toImageUrl(cfg.hourImage) !== "")
        || (minuteStyleResolved === "image" && toImageUrl(cfg.minuteImage) !== "")
        || (secondStyleResolved === "image" && toImageUrl(cfg.secondImage) !== "")
    readonly property bool anyVisibleHand: (hourStyleResolved !== "none" && (hourStyleResolved !== "image" || toImageUrl(cfg.hourImage) !== ""))
        || (minuteStyleResolved !== "none" && (minuteStyleResolved !== "image" || toImageUrl(cfg.minuteImage) !== ""))
        || (secondStyleResolved !== "none" && (secondStyleResolved !== "image" || toImageUrl(cfg.secondImage) !== ""))
    readonly property color ink: filled ? app.fgPrimary : app.primary
    readonly property color strong: filled ? app.fgPrimary : Qt.tint(app.primary, Qt.alpha(app.fgSurface, 0.65))
    readonly property real s: app.now.getSeconds() + (cfg.motion === "smooth" ? app.now.getMilliseconds() / 1000 : 0)
    readonly property real m: app.now.getMinutes() + s / 60
    readonly property real h: app.now.getHours() % 12 + m / 60
    readonly property string faceUrl: toImageUrl(cfg.faceImage)

    // ---- spring motion ----
    // the face is calmer than the buttons: still until the setting passes 50%
    readonly property real bounce: Math.max(0, M3Motion.bounciness - 0.5)
    readonly property bool pictureShape: cfg.shape === "image" && faceUrl !== ""
    property string shapeKey: cfg.shape        // what is on screen now
    property var fromRadii: Shapes.radii(cfg.shape)
    property var toRadii: fromRadii
    property real fromFit: Shapes.fit[cfg.shape] || 1
    readonly property var radii: Shapes.blend(fromRadii, toRadii, morph.value)
    // shrink the dial while a tighter shape is showing
    readonly property real shrink: Math.min(1, (fromFit + ((Shapes.fit[shapeKey] || 1) - fromFit) * Math.max(0, Math.min(1, morph.value))) / fit)
    property int presses: 0
    readonly property real targetFaceScale: Math.max(0.01, (cfg.faceSize || 100) / 100)
    property bool _faceReady: false
    Component.onCompleted: _faceReady = true
    onTargetFaceScaleChanged: {
        if (!_faceReady || !M3Motion.animationsEnabled) return
        // gentle expressive morph pulse as the face smoothly springs to its new size
        jiggle.kick(45 * Math.max(0.3, M3Motion.bounciness))
    }
    scale: squash.value

    // smooth morphing spring when Face size % setting is applied
    M3Spring { id: faceScale; target: f.targetFaceScale; stiffness: 180; damping: Math.max(0.45, 0.85 - 0.35 * M3Motion.bounciness); epsilon: 0.002 }
    readonly property real faceScaleValue: faceScale.value
    // looser than the rest so the in-and-out is easy to see
    M3Spring { id: squash; target: 1; stiffness: 300; damping: Math.max(0.15, 1 - 1.4 * f.bounce) }
    // hands, ticks, numbers and date rock a little after the face
    M3Spring { id: jiggle; stiffness: 260; epsilon: 0.02; damping: Math.max(0.15, 1 - 1.4 * f.bounce) }
    M3Spring { id: spin; stiffness: 200; damping: 1 - 0.8 * f.bounce; epsilon: 0.05 }
    M3Spring { id: morph; target: 1; stiffness: 200; damping: 1 - 0.8 * f.bounce }
    // presses closer together than this count as one run
    Timer { id: burst; interval: 700 }

    function press() { squash.target = 1 - 0.04 - 0.05 * bounce }
    function release() { squash.target = 1 }

    // returns true when this press changed the shape
    function tap() {
        presses = burst.running ? presses + 1 : 1
        burst.restart()
        squash.target = 1
        jiggle.kick(140 * bounce)
        squash.kick(-(1.8 + 2.4 * bounce))           // in, then out past rest
        const changed = presses % 5 === 0 && !pictureShape
        if (changed) morphTo(Shapes.next(shapeKey))
        // a quarter turn, rounded up to where this shape sits upright again
        const step = Shapes.period[shapeKey] || 90
        spin.target = Math.ceil((spin.target + 90 - 0.001) / step) * step
        return changed
    }
    function morphTo(key) {
        fromFit = shrink * fit
        fromRadii = radii
        toRadii = Shapes.radii(key)
        shapeKey = key
        morph.snap(0)
        morph.target = 1
    }
    function resetShape() {
        shapeKey = cfg.shape
        fromFit = Shapes.fit[cfg.shape] || 1
        fromRadii = Shapes.radii(cfg.shape)
        toRadii = fromRadii
        morph.snap(1)
        spin.snap(0)
        presses = 0
    }
    readonly property string baseShape: cfg.shape
    onBaseShapeChanged: resetShape()

    function paintShape(c, w, h, color) {
        const R = f.r, mid = w / 2, list = f.radii
        c.reset()
        c.clearRect(0, 0, w, h)
        c.beginPath()
        const turn = spin.value * Math.PI / 180, step = 2 * Math.PI / list.length
        for (let i = 0; i < list.length; i++) {
            const a = i * step + turn, d = R * list[i]
            c.lineTo(mid + d * Math.sin(a), mid - d * Math.cos(a))
        }
        c.closePath()
        c.fillStyle = color
        c.fill()
    }

    // Background shape layer: Face size % morphs/scales only this layer (hands, numerals,
    // ticks, date, and center dot remain at normal size)
    Item {
        id: faceLayer
        anchors.fill: parent
        scale: faceScale.value

        // "image" shape: the picture as it is, transparency included
        Image {
            anchors.fill: parent
            visible: f.pictureShape
            opacity: status === Image.Ready ? 1 : 0
            rotation: spin.value
            source: visible ? f.faceUrl : ""
            sourceSize: visible && f.isSvg(f.faceUrl)
                ? Qt.size(
                    Math.max(1, Math.min(4096, Math.round(width * Math.max(1, f.targetFaceScale) * f.dpr))),
                    Math.max(1, Math.min(4096, Math.round(height * Math.max(1, f.targetFaceScale) * f.dpr)))
                  )
                : undefined
            fillMode: Image.PreserveAspectFit
            autoTransform: true
            asynchronous: true
            cache: false
            smooth: true
            mipmap: false
        }

        Canvas {
            id: shape
            visible: !f.pictureShape && !f.clearBg
            // room around the face for the morph to overshoot
            readonly property real room: Math.ceil(f.width * 0.2)
            anchors.fill: parent
            anchors.margins: -room
            property color fill: f.bg
            property var points: f.radii
            property real angle: spin.value
            onFillChanged: requestPaint()
            onPointsChanged: requestPaint()
            onAngleChanged: requestPaint()
            onPaint: f.paintShape(getContext("2d"), width, height, fill)
        }

        readonly property size maskTexSize: Qt.size(
            Math.max(1, Math.min(4096, Math.round(shape.width * Math.max(1, f.targetFaceScale) * f.dpr))),
            Math.max(1, Math.min(4096, Math.round(shape.height * Math.max(1, f.targetFaceScale) * f.dpr)))
        )

        // White shape mask matching `shape` 1:1 so face design images clip cleanly with full alpha
        Canvas {
            id: shapeMask
            anchors.fill: shape
            visible: false
            layer.enabled: faceClip.visible
            layer.smooth: true
            layer.textureSize: faceLayer.maskTexSize
            property var points: f.radii
            property real angle: spin.value
            onPointsChanged: if (faceClip.visible) requestPaint()
            onAngleChanged: if (faceClip.visible) requestPaint()
            onWidthChanged: if (faceClip.visible) requestPaint()
            onHeightChanged: if (faceClip.visible) requestPaint()
            Component.onCompleted: if (faceClip.visible) requestPaint()
            onPaint: f.paintShape(getContext("2d"), width, height, "white")
        }

        // "image" face design: proper Image (supports transparent PNG, SVG/SVGZ, WebP, AVIF, GIF, etc.)
        // stays upright while the shape outline spins/morphs around it
        Item {
            id: faceClip
            anchors.fill: shape
            visible: !f.pictureShape && f.design === "image" && f.faceUrl !== ""
            layer.enabled: visible
            layer.smooth: true
            layer.textureSize: faceLayer.maskTexSize
            layer.effect: MultiEffect {
                maskEnabled: true
                maskSource: shapeMask
                // Qt 6 MultiEffect smoothstep anti-aliasing (0.5 / 1.0 avoids jagged mask edges)
                maskThresholdMin: 0.5
                maskSpreadAtMin: 1.0
                autoPaddingEnabled: false
            }
            onVisibleChanged: if (visible) shapeMask.requestPaint()
            Image {
                x: shape.room; y: shape.room
                width: f.width; height: f.height
                opacity: status === Image.Ready ? 1 : 0
                source: faceClip.visible ? f.faceUrl : ""
                sourceSize: faceClip.visible && f.isSvg(f.faceUrl)
                    ? Qt.size(
                        Math.max(1, Math.min(4096, Math.round(width * Math.max(1, f.targetFaceScale) * f.dpr))),
                        Math.max(1, Math.min(4096, Math.round(height * Math.max(1, f.targetFaceScale) * f.dpr)))
                      )
                    : undefined
                fillMode: Image.PreserveAspectFit
                autoTransform: true
                asynchronous: true
                cache: false
                smooth: true
                mipmap: false
            }
        }
    }

    // everything on the dial; it wiggles with the face but never turns with it
    Item {
    id: dial
    anchors.fill: parent
    scale: f.shrink
    rotation: jiggle.value

    Repeater {
        model: f.design === "numeral" ? [12, 3, 6, 9] : []
        Text {
            required property int modelData
            // your hand-tuned proportions
            readonly property var at: ({ 12: [0.50, 0.23, 1.00], 3: [0.82, 0.51, 0.55], 6: [0.50, 0.82, 0.58], 9: [0.18, 0.51, 0.55] })[modelData]
            x: f.r * 2 * at[0] - width / 2
            y: f.r * 2 * at[1] - height / 2
            width: f.r * at[2]; height: f.r
            fontSizeMode: Text.Fit
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            text: modelData
            // softer than the minute hand, so the two stay apart
            color: f.clearBg ? Qt.alpha(f.ink, 0.65) : Qt.tint(f.bg, Qt.alpha(f.ink, 0.45))
            font { family: f.cfg.faceFont; pixelSize: f.r * 1.05; weight: Font.Black }
        }
    }

    // sticks: a tall one each hour, four short between
    Repeater {
        model: f.design === "sticks" ? 60 : 0
        Item {
            required property int index
            readonly property bool major: index % 5 === 0
            anchors.fill: parent
            rotation: index * 6
            Rectangle {
                width: f.r * (parent.major ? 0.0275 : 0.017)
                height: f.r * (parent.major ? 0.097 : 0.053)
                radius: width / 2
                antialiasing: true
                x: f.r - width / 2
                y: f.r - f.r * f.fit * (parent.major ? 0.975 : 0.968)
                color: f.ink
            }
        }
    }

    // "\n" or "|" in the format starts a new line
    readonly property string dateText: cfg.dateFormat.split(/\\n|\|/).map(p => Qt.locale().toString(app.now, p.trim())).join("\n")
    readonly property real dateScale: cfg.dateSize / 100
    Item {
        x: f.r * (f.cfg.dateX || 0) / 100
        y: f.r * (f.cfg.dateY || 0) / 100
        width: dial.width
        height: dial.height
        Repeater {
            model: f.cfg.dateMode === "orbit" ? dial.dateText.split("\n").length : 0
            Item {
                id: row
                required property int index
                readonly property string label: dial.dateText.split("\n")[index] || ""
                // distance of this line from the rim, as a share of the radius
                readonly property real inset: 0.2 + index * 0.14 * dial.dateScale
                anchors.fill: parent
                rotation: (f.s * 6 + 180) % 360
                Repeater {
                    model: row.label.length
                    Item {
                        required property int index
                        anchors.fill: parent
                        rotation: (index - (row.label.length - 1) / 2) * 4.5 * dial.dateScale / Math.max(0.3, 1 - row.inset)
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: f.r * row.inset - height / 2
                            text: row.label.charAt(parent.index)
                            color: f.strong
                            font { family: f.cfg.dateFont; pixelSize: f.r * 0.11 * dial.dateScale }
                        }
                    }
                }
            }
        }
    }

    Text {
        readonly property string pos: f.cfg.datePos
        visible: f.cfg.dateMode === "fixed"
        x: f.r - width / 2 + (pos === "left" ? -0.45 : pos === "right" ? 0.45 : 0) * f.r + f.r * (f.cfg.dateX || 0) / 100
        y: f.r - height / 2 + (pos === "top" ? -0.55 : pos === "bottom" ? 0.55 : pos === "center" ? 0.25 : 0) * f.r + f.r * (f.cfg.dateY || 0) / 100
        z: 1
        text: dial.dateText
        horizontalAlignment: Text.AlignHCenter
        color: f.strong
        font { family: f.cfg.dateFont; pixelSize: f.r * 0.12 * dial.dateScale }
    }

    component Hand: Item {
        id: hand
        property string style
        property real len
        property real thick
        property color tint
        property string image
        property real wide: 1
        readonly property string imgUrl: f.toImageUrl(image)
        anchors.fill: parent
        visible: style !== "none"
        Rectangle {
            visible: hand.style !== "image" && hand.style !== "dot"
            readonly property real w: hand.thick
            width: w; radius: w / 2
            height: hand.len + w / 2
            x: f.r - w / 2; y: f.r - hand.len
            antialiasing: true
            color: hand.style === "outline" ? "transparent" : hand.tint
            border.color: hand.tint
            border.width: hand.style === "outline" ? Math.max(2, f.r * 0.028) : 0
        }
        Rectangle {
            visible: hand.style === "dot"
            width: hand.thick; height: width; radius: width / 2
            x: f.r - width / 2; y: f.r - hand.len
            antialiasing: true
            color: hand.tint
        }
        // image points up, its bottom edge sits on the centre
        Image {
            id: handImg
            readonly property bool active: hand.style === "image" && hand.imgUrl !== ""
            readonly property real ratio: implicitHeight > 0 ? implicitWidth / implicitHeight : 1
            visible: active
            opacity: status === Image.Ready ? 1 : 0
            source: active ? hand.imgUrl : ""
            sourceSize: active && f.isSvg(hand.imgUrl)
                ? Qt.size(
                    Math.max(1, Math.min(4096, Math.round(Math.max(16, hand.len) * Math.max(1, hand.wide) * f.dpr * 4))),
                    Math.max(1, Math.min(4096, Math.round(Math.max(16, hand.len) * f.dpr)))
                  )
                : undefined
            height: hand.len
            width: height * ratio * hand.wide
            x: f.r - width / 2
            y: f.r - height
            fillMode: hand.wide === 1 ? Image.PreserveAspectFit : Image.Stretch
            autoTransform: true
            asynchronous: true
            cache: false
            smooth: true
            mipmap: false
        }
    }

    Hand {
        style: f.hourStyleResolved
        image: f.cfg.hourImage
        wide: f.cfg.hourWidth / 100
        rotation: f.h * 30
        len: f.r * 0.47 * f.cfg.hourSize / 100
        thick: f.r * (style === "line" ? 0.03 : f.scallop ? 0.16 : 0.115) * f.cfg.hourWidth / 100
        tint: f.filled ? Qt.tint(f.bg, Qt.alpha(f.ink, 0.65)) : f.strong
    }
    Hand {
        style: f.minuteStyleResolved
        image: f.cfg.minuteImage
        wide: f.cfg.minuteWidth / 100
        rotation: f.m * 6
        len: f.r * (f.scallop ? 0.6 : 0.67) * f.cfg.minuteSize / 100
        thick: f.r * (style === "line" ? 0.03 : f.scallop ? 0.17 : 0.11) * f.cfg.minuteWidth / 100
        tint: f.ink
    }
    Hand {
        style: f.secondStyleResolved
        image: f.cfg.secondImage
        wide: f.cfg.secondWidth / 100
        rotation: f.s * 6
        // the dot dips into a shape's notches instead of hanging over the edge
        readonly property real ride: style !== "dot" || f.pictureShape ? 1
            : Math.min(1, Math.min(1, Shapes.at(f.radii, f.s * 6 - spin.value) / 0.92) / f.shrink)
        len: f.r * (style === "dot" ? 0.86 * ride : 0.74) * f.cfg.secondSize / 100
        thick: Math.max(1, f.r * (style === "dot" ? 0.17 : 0.02) * f.cfg.secondWidth / 100)
        tint: f.filled ? f.ink : f.app.fgSurface
    }
    Rectangle {
        anchors.centerIn: parent
        visible: !f.scallop && f.anyVisibleHand && !f.hasImageHand
        width: f.r * 0.055; height: width; radius: width / 2
        antialiasing: true
        color: f.app.fgSurface
    }
    }
}
