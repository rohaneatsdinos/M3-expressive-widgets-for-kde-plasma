import QtQuick
import "../m3"
import "../shapes.js" as Shapes
import "../weather.js" as Weather

Item {
    id: root
    required property var weather
    required property var palette_
    readonly property var cfg: weather.cfg
    // calm unless bounciness goes past 50%
    readonly property real bounce: Math.max(0, M3Motion.bounciness - 0.5)
    readonly property string shapeKey: cfg.pillShape
    readonly property bool pictureRequested: shapeKey === "image" && cfg.pillImage !== ""
    readonly property bool picture: pictureRequested && shapeImage.status === Image.Ready
    readonly property var now_: weather.forecast?.now ?? null
    property date today: new Date()
    Timer { interval: 10000; repeat: true; running: root.cfg.pillShowDate; onTriggered: root.today = new Date() }

    // the capsule as one radius per angle, so it can morph like the other shapes
    function capsule(tilt) {
        const out = [], L = 0.201, R = 0.859
        for (let i = 0; i < 360; i++) {
            const a = (i - 90 - tilt) * Math.PI / 180, c = Math.abs(Math.cos(a)), s = Math.abs(Math.sin(a))
            let r = s > 0 ? R / s : 99
            if (r * c > L) r = L * c + Math.sqrt(Math.max(0, R * R - L * L * s * s))
            out.push(r)
        }
        return out
    }
    readonly property var wanted: shapeKey === "capsule" || shapeKey === "image" ? capsule(0) : Shapes.radii(shapeKey)
    property var fromRadii: []
    property var toRadii: []
    readonly property var radii: fromRadii.length ? Shapes.blend(fromRadii, toRadii, morph.value) : wanted
    onWantedChanged: {
        fromRadii = toRadii.length ? radii : wanted
        toRadii = wanted
        morph.snap(0)
        morph.target = 1
        spin.snap(0)
    }
    Component.onCompleted: { fromRadii = wanted; toRadii = wanted; morph.snap(1) }

    Item {
        id: canvas
        // Laid out once at the final size, then scaled by springs while it gets
        // there, so text never re-wraps or steps between font sizes mid-motion.
        readonly property real targetSide: Math.max(1, Math.min(root.width, root.height) - 8)
        width: targetSide
        height: width
        x: centreX.value - width / 2
        y: centreY.value - height / 2
        property bool live: false
        Timer { interval: 250; running: true; onTriggered: canvas.live = true }
        M3Spring { id: centreX; token: "defaultSpatial"; target: root.width / 2; immediate: !canvas.live; epsilon: 0.1;}
        M3Spring { id: centreY; token: "defaultSpatial"; target: root.height / 2; immediate: !canvas.live; epsilon: 0.1;}
        M3Spring { id: sideShape; token: "defaultSpatial"; target: canvas.targetSide; immediate: !canvas.live; epsilon: 0.1;}
        M3Spring { id: sideIcon; token: "fastSpatial"; target: canvas.targetSide; immediate: !canvas.live; epsilon: 0.1;}
        M3Spring { id: sideText; token: "defaultSpatial"; target: canvas.targetSide; immediate: !canvas.live; epsilon: 0.1;}
        readonly property real shapeScale: Math.max(0, sideShape.value) / targetSide
        // icon and text relative to the shape
        readonly property real iconLead: sideIcon.value / Math.max(1, sideShape.value)
        readonly property real textFollow: sideText.value / Math.max(1, sideShape.value)
        scale: shapeScale
        M3Spring { id: squash; token: "fastSpatial"; target: 1;}
        M3Spring { id: spin; token: "defaultSpatial"; epsilon: 0.05;}
        M3Spring { id: tiltSpring; token: "defaultSpatial"; target: root.cfg.pillAngle; immediate: !canvas.live; epsilon: 0.05;}
        M3Spring { id: morph; token: "defaultSpatial"; target: 1;}

        Image {
            id: shapeImage
            anchors.fill: parent
            visible: root.picture
            scale: squash.value
            rotation: spin.value + tiltSpring.value
            source: root.pictureRequested ? root.cfg.pillImage : ""
            fillMode: Image.PreserveAspectFit
            sourceSize: Qt.size(512, 512)
            asynchronous: true
            autoTransform: true
            smooth: true
            mipmap: false
        }
        Canvas {
            id: art
            visible: !root.picture
            scale: squash.value
            readonly property real room: canvas.width * 0.15
            anchors.fill: parent
            anchors.margins: -room
            property var points: root.radii
            property real turn: spin.value
            property real tilt: tiltSpring.value
            property color fill: root.palette_.surface
            onPointsChanged: requestPaint()
            onTurnChanged: requestPaint()
            onTiltChanged: requestPaint()
            onFillChanged: requestPaint()
            onPaint: {
                const c = getContext("2d"), m = width / 2, R = canvas.width / 2
                const list = points.map((r, i) => {
                    const a = i * 2 * Math.PI / points.length
                    return [r * Math.sin(a), -r * Math.cos(a)]
                })
                // the middle of the area, which for a pentagon or gem is not the middle of its box
                let area = 0, cx = 0, cy = 0
                for (let i = 0; i < list.length; i++) {
                    const p = list[i], q = list[(i + 1) % list.length], k = p[0] * q[1] - q[0] * p[1]
                    area += k; cx += (p[0] + q[0]) * k; cy += (p[1] + q[1]) * k
                }
                if (area) { cx /= 3 * area; cy /= 3 * area }
                const rot = (x, y, deg) => {
                    const t = deg * Math.PI / 180
                    return [x * Math.cos(t) - y * Math.sin(t), x * Math.sin(t) + y * Math.cos(t)]
                }
                c.reset()
                c.beginPath()
                for (const p of list) {
                    // spin about the shape's own middle, then apply the fixed tilt as before
                    const q = rot(p[0] - cx, p[1] - cy, turn)
                    const v = rot(q[0] + cx, q[1] + cy, tilt)
                    c.lineTo(m + R * v[0], m + R * v[1])
                }
                c.closePath()
                c.fillStyle = fill
                c.fill()
            }
        }

        // a line of text centred on a point given in percent of the widget
        component Spot: Text {
            property real px: 50
            property real py: 50
            property real pct: 10
            property real tilt: 0
            x: canvas.width * sx.value / 100 - width / 2
            y: canvas.height * sy.value / 100 - height / 2
            rotation: tilt
            font.pixelSize: Math.max(1, canvas.width * ss.value / 100)
            textFormat: Text.PlainText
            color: root.palette_.text
            M3Spring { id: sx; token: "defaultSpatial"; target: px; epsilon: 0.1;}
            M3Spring { id: sy; token: "defaultSpatial"; target: py; epsilon: 0.1;}
            M3Spring { id: ss; token: "defaultSpatial"; target: pct; epsilon: 0.1;}
        }

        // text and icon spring along with the shape behind them
        Item {
        anchors.fill: parent
        scale: (1 + (squash.value - 1) * 0.25) * canvas.textFollow
        Label {
            visible: root.cfg.pillShowNumber
            width: canvas.width
            x: canvas.width * numberX.value / 100 - width / 2
            line: canvas.height * numberY.value / 100
            size: canvas.width * 0.39 * numberSize.value / 100
            horizontalAlignment: Text.AlignHCenter
            font.family: root.weather.numberFont
            font.weight: Font.Bold
            color: root.palette_.text
            text: root.weather.formatTemp(root.now_?.temp)
        }
        WeatherIcon {
            z: 100
            visible: root.cfg.pillShowIcon
            width: canvas.width * 0.36 * iconSize.value / 100
            height: width
            x: canvas.width * iconX.value / 100 - width / 2
            y: canvas.height * iconY.value / 100 - height / 2
            scale: canvas.iconLead / canvas.textFollow
            sample: root.now_
            dark: root.palette_.dark
            custom: root.weather.customIcons
        }
        M3Spring { id: numberX; token: "defaultSpatial"; target: root.cfg.pillNumberX; epsilon: 0.1;}
        M3Spring { id: numberY; token: "defaultSpatial"; target: root.cfg.pillNumberY; epsilon: 0.1;}
        M3Spring { id: numberSize; token: "defaultSpatial"; target: root.cfg.pillNumberSize; epsilon: 0.1;}
        M3Spring { id: iconX; token: "defaultSpatial"; target: root.cfg.pillIconX; epsilon: 0.1;}
        M3Spring { id: iconY; token: "defaultSpatial"; target: root.cfg.pillIconY; epsilon: 0.1;}
        M3Spring { id: iconSize; token: "defaultSpatial"; target: root.cfg.pillIconSize; epsilon: 0.1;}

        // weather in words, e.g. "Clear day"
        Spot {
            visible: root.cfg.pillShowCondition && root.now_ !== null
            px: root.cfg.pillConditionX; py: root.cfg.pillConditionY
            pct: root.cfg.pillConditionSize; tilt: root.cfg.pillConditionTilt
            font.family: root.weather.textFont
            font.weight: Font.Bold
            text: root.now_ ? Weather.condition(root.now_.code, root.now_.isDay) : ""
        }
        Spot {
            visible: root.cfg.pillShowDate
            px: root.cfg.pillDateX; py: root.cfg.pillDateY
            pct: root.cfg.pillDateSize; tilt: root.cfg.pillDateTilt
            font.family: root.weather.textFont
            font.weight: Font.Bold
            text: Qt.formatDateTime(root.today, root.cfg.pillDateFormat)
        }

        // today's high and low: side by side, or stacked in either order
        Item {
            id: highLow
            visible: root.cfg.pillShowHighLow && root.now_ !== null
            readonly property bool stacked: root.cfg.pillHighLowLayout > 0
            readonly property bool lowOnTop: root.cfg.pillHighLowLayout === 2
            readonly property real gap: canvas.width * hlGap.value / 100
            readonly property real fontSize: Math.max(1, canvas.width * hlSize.value / 100)
            width: stacked ? Math.max(high.width, low.width) : high.width + gap + low.width
            height: stacked ? high.height + gap + low.height : high.height
            x: canvas.width * hlX.value / 100 - width / 2
            y: canvas.height * hlY.value / 100 - height / 2
            Text {
                id: high
                x: highLow.stacked ? (highLow.width - width) / 2 : 0
                y: highLow.stacked && highLow.lowOnTop ? low.height + highLow.gap : 0
                font.family: root.weather.numberFont
                font.weight: Font.Bold
                font.pixelSize: highLow.fontSize
                textFormat: Text.PlainText
                color: root.palette_.text
                text: "↑" + root.weather.formatTemp(root.weather.forecast?.high)
            }
            Text {
                id: low
                x: highLow.stacked ? (highLow.width - width) / 2 : high.width + highLow.gap
                y: highLow.stacked && !highLow.lowOnTop ? high.height + highLow.gap : 0
                font: high.font
                textFormat: Text.PlainText
                color: root.palette_.text
                text: "↓" + root.weather.formatTemp(root.weather.forecast?.low)
            }
            M3Spring { id: hlX; token: "defaultSpatial"; target: root.cfg.pillHighLowX; epsilon: 0.1 }
            M3Spring { id: hlY; token: "defaultSpatial"; target: root.cfg.pillHighLowY; epsilon: 0.1 }
            M3Spring { id: hlSize; token: "defaultSpatial"; target: root.cfg.pillHighLowSize; epsilon: 0.1 }
            M3Spring { id: hlGap; token: "defaultSpatial"; target: root.cfg.pillHighLowGap; epsilon: 0.1 }
        }
        }
    }
    MouseArea {
        anchors.fill: parent
        onPressed: squash.target = 0.96
        onCanceled: squash.target = 1
        onReleased: squash.target = 1
        onClicked: {
            squash.kick(-(1.2 + 1.6 * root.bounce))
            if (root.picture) return
            // turn to the next angle where this shape sits upright again
            const step = ({ capsule: 180, clover8: 45, bun: 180, cookie: 30, gem: 360, pentagon: 72 })[root.shapeKey] || 180
            spin.target = Math.ceil((spin.target + 60) / step) * step
        }
    }
}
