import QtQuick
import "m3"
import "shapes.js" as Shapes

Item {
    id: f
    property var app
    readonly property var cfg: app.cfg
    readonly property real r: width / 2
    readonly property bool filled: cfg.tone === "filled"
    readonly property color bg: filled ? app.primary : cfg.tone === "container" ? app.container : app.surface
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
                    if (s.startsWith("/")) return "file://" + s
                        return s
    }
    function isSvg(p) {
        return /\.svgz?(\?.*)?$/i.test(String(p || ""))
    }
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
    scale: squash.value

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

    // "image" shape: the picture as it is, transparency included
    Image {
        anchors.fill: parent
        visible: f.pictureShape
        rotation: spin.value
        source: visible ? f.faceUrl : ""
        sourceSize: visible && f.isSvg(f.faceUrl)
        ? Qt.size(Math.max(1, Math.round(width)), Math.max(1, Math.round(height)))
        : Qt.size(0, 0)
        fillMode: Image.PreserveAspectFit
        asynchronous: true
        smooth: true
        mipmap: !f.isSvg(f.faceUrl)
    }

    Canvas {
        id: shape
        visible: !f.pictureShape
        // room around the face for the morph to overshoot
        readonly property real room: Math.ceil(f.width * 0.2)
        anchors.fill: parent
        anchors.margins: -room
        property color fill: f.bg
        property var points: f.radii
        property real angle: spin.value
        property string design: f.design
        property string img: f.faceUrl
        onFillChanged: requestPaint()
        onPointsChanged: requestPaint()
        onAngleChanged: requestPaint()
        onDesignChanged: requestPaint()
        onImgChanged: { if (img) loadImage(img); requestPaint() }
        onImageLoaded: requestPaint()
        Component.onCompleted: if (img) loadImage(img)
        onPaint: {
            const c = getContext("2d"), R = f.r, mid = width / 2, list = points
            c.reset()
            c.clearRect(0, 0, width, height)
            c.beginPath()
            const turn = angle * Math.PI / 180, step = 2 * Math.PI / list.length
            for (let i = 0; i < list.length; i++) {
                const a = i * step + turn, d = R * list[i]
                c.lineTo(mid + d * Math.sin(a), mid - d * Math.cos(a))
            }
            c.closePath()
            c.fillStyle = fill
            c.fill()
            // the picture stays upright while the outline turns around it
            if (design === "image" && img && isImageLoaded(img)) {
                c.save()
                c.clip()
                c.drawImage(img, room, room, f.width, f.height)
                c.restore()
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
            color: Qt.tint(f.bg, Qt.alpha(f.ink, 0.45))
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
            color: hand.tint
        }
        // image points up, its bottom edge sits on the centre
        Image {
            id: handImg
            readonly property bool active: hand.style === "image" && hand.imgUrl !== ""
            readonly property real ratio: implicitHeight > 0 ? implicitWidth / implicitHeight : 1
            visible: active
            source: active ? hand.imgUrl : ""
            height: hand.len
            width: height * ratio * hand.wide
            x: f.r - width / 2
            y: f.r - height
            fillMode: Image.Stretch
            asynchronous: false
            cache: false
            smooth: true
            mipmap: false
        }
    }

    Hand {
        style: f.pick(f.cfg.hourStyle, "pill")
        image: f.cfg.hourImage
        wide: f.cfg.hourWidth / 100
        rotation: f.h * 30
        len: f.r * 0.47 * f.cfg.hourSize / 100
        thick: f.r * (style === "line" ? 0.03 : f.scallop ? 0.16 : 0.115) * f.cfg.hourWidth / 100
        tint: f.filled ? Qt.tint(f.bg, Qt.alpha(f.ink, 0.65)) : f.strong
    }
    Hand {
        style: f.pick(f.cfg.minuteStyle, f.scallop ? "pill" : "line")
        image: f.cfg.minuteImage
        wide: f.cfg.minuteWidth / 100
        rotation: f.m * 6
        len: f.r * (f.scallop ? 0.6 : 0.67) * f.cfg.minuteSize / 100
        thick: f.r * (style === "line" ? 0.03 : f.scallop ? 0.17 : 0.11) * f.cfg.minuteWidth / 100
        tint: f.ink
    }
    Hand {
        style: f.pick(f.cfg.secondStyle, f.scallop ? "dot" : "line")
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
        visible: !f.scallop
        width: f.r * 0.055; height: width; radius: width / 2
        color: f.app.fgSurface
    }
    }
}
