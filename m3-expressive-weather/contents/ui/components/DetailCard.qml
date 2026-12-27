import QtQuick
import "../m3"
import "../shapes.js" as Shapes
import "../weather.js" as Weather
import "../moon.js" as Moon

Item {
    id: c
    property string kind
    property real size: 100
    property var weather
    property var palette_

    width: size; height: size
    readonly property bool meter: kind === "pressure" || kind === "aqi"
    readonly property var d: weather.forecast?.detail ?? null
    readonly property bool imperial: weather.fahrenheit
    readonly property bool round: ["wind", "visibility", "pressure", "aqi"].indexOf(kind) >= 0
    readonly property color fill: Qt.tint(palette_.surface, Qt.alpha(palette_.accent, 0.5))
    readonly property var moon: kind === "moon" && d && weather.place
        ? Moon.pass(d.at, weather.place.latitude, weather.place.longitude) : null
    readonly property var info: {
        if (!d) return ["", "", "", ""]
        const n = (v, k) => v === undefined || v === null ? "--" : (v * (k || 1)).toFixed(0)
        const speed = imperial ? 0.621371 : 1, unit = imperial ? " mph" : " km/h"
        switch (kind) {
        case "precipitation": return ["Precipitation", imperial ? (d.rainToday / 25.4).toFixed(2) : n(d.rainToday), imperial ? "in" : "mm", "Today"]
        case "wind": return ["Wind", n(d.wind, speed), unit, "Gusts: " + n(d.gusts, speed) + unit]
        case "humidity": return ["Humidity", n(d.humidity), "%", "Dew point " + weather.formatTemp(d.dew)]
        case "uv": return ["UV index", n(d.uv), "", d.uv < 3 ? "Low" : d.uv < 6 ? "Moderate" : d.uv < 8 ? "High" : d.uv < 11 ? "Very high" : "Extreme"]
        case "visibility": return ["Visibility", n(d.visibility, imperial ? 0.000621371 : 0.001), imperial ? " mi" : " km",
                                   d.visibility < 4000 ? "Poor" : d.visibility < 10000 ? "Moderate" : "Good"]
        case "pressure": return weather.cfg.pressureUnit === 1
            ? ["Pressure", (d.pressure * 0.750062).toFixed(1), "", "mmHg"] : ["Pressure", n(d.pressure), "", "hPa"]
        case "sun": return ["Sun", "", "", ""]
        case "moon": return ["Moon", "", "", Moon.phaseName(Moon.phase(d.at))]
        case "aqi": {
            if (aqi === null) return ["Air quality", "--", "", "No data"]
            const eu = weather.cfg.aqiScale === 1
            return ["Air quality", n(aqi), "", eu ? ["Good", "Fair", "Moderate", "Poor", "Very poor", "Extreme"][band]
                                                 : ["Good", "Moderate", "Sensitive", "Unhealthy", "Very poor", "Hazardous"][band]]
        }
        case "pollen": {
            let top = "", most = 0
            for (const k of ["alder", "birch", "grass", "mugwort", "olive", "ragweed"]) {
                const v = weather.air ? weather.air[k + "_pollen"] : null
                if (v != null && v >= most) { most = v; top = k.charAt(0).toUpperCase() + k.slice(1) }
            }
            return ["Pollen", n(most), "", most < 1 ? "None" : top + (most < 10 ? " · Low" : most < 50 ? " · Medium" : " · High")]
        }
        }
        return ["", "", "", ""]
    }
    readonly property var aqi: {
        const v = weather.air ? (weather.cfg.aqiScale === 1 ? weather.air.european_aqi : weather.air.us_aqi) : null
        return v === undefined ? null : v
    }
    readonly property int band: {
        const edges = weather.cfg.aqiScale === 1 ? [20, 40, 60, 80, 100] : [50, 100, 150, 200, 300]
        let i = 0
        while (i < 5 && aqi > edges[i]) i++
        return i
    }
    // rise and set, shown apart under the two ends of the arc
    readonly property var times: {
        const t = kind === "sun" && d ? [d.sunrise, d.sunset] : kind === "moon" && moon ? [moon.rise, moon.set] : null
        return t ? [Weather.clock(t[0], d.offset), Weather.clock(t[1], d.offset)] : []
    }
    // 0..1 position of the thing this card measures
    readonly property real level: {
        if (!d) return 0
        const part = (a, b) => Math.max(0, Math.min(1, (d.at - a) / (b - a)))
        if (kind === "aqi") return Math.min(1, (aqi || 0) / (weather.cfg.aqiScale === 1 ? 100 : 300))
        if (kind === "humidity") return d.humidity / 100
        if (kind === "pressure") return Math.max(0, Math.min(1, (d.pressure - 960) / 80))
        if (kind === "uv") return Math.min(5, Math.floor((d.uv || 0) / 2.2))
        if (kind === "sun") return part(d.sunrise, d.sunset)
        if (kind === "moon") return moon ? part(moon.rise, moon.set) : 0
        return 0
    }

    M3Spring { id: grow; token: "slowSpatial"; value: 0; onValueChanged: art.requestPaint() }
    M3Spring { id: turn; token: "slowSpatial"; target: c.d ? (c.d.direction || 0) + 180 : 0; epsilon: 0.1; onValueChanged: art.requestPaint() }
    onLevelChanged: grow.target = level
    Component.onCompleted: grow.target = level
    onSizeChanged: art.requestPaint()
    onFillChanged: art.requestPaint()
    // the humidity wave only runs while you point at it, so an idle desktop costs nothing
    property real phase: 0
    FrameAnimation {
        running: c.kind === "humidity" && touch.containsMouse && M3Motion.animationsEnabled
        onTriggered: { c.phase += frameTime * 4; art.requestPaint() }
    }

    // wind and visibility answer a click like the bar and pill do: a springy press, then a spin
    readonly property bool springy: kind === "wind" || kind === "visibility"
    M3Press { id: press; down: c.springy && (touch.pressed || c.held); onValueChanged: art.requestPaint() }
    M3Spring {
        id: spin; token: "defaultSpatial"; epsilon: 0.05;
        onValueChanged: art.requestPaint()
    }

    // sun and moon: pointing at the card sends them once round, settling back in place
    readonly property bool sky: kind === "sun" || kind === "moon"
    readonly property real cloud: weather.forecast?.now.cloud ?? 0
    M3Spring { id: orbit; stiffness: 28; damping: 1; epsilon: 0.001; onValueChanged: art.requestPaint() }
    M3Spring { id: bloom; token: "fastSpatial"; target: c.sky && touch.containsMouse ? 1 : 0; onValueChanged: art.requestPaint() }
    readonly property bool daytime: !!(weather.forecast?.now.isDay)
    onCloudChanged: art.requestPaint()
    onDaytimeChanged: art.requestPaint()

    Canvas {
        id: art
        anchors.fill: parent
        onPaint: {
            const x = getContext("2d"), S = width, full = 2 * Math.PI, m = S / 2
            x.reset()
            x.scale(S / 100, S / 100)
            function ring(r) { x.beginPath(); x.arc(50, 50, r, 0, full) }
            // one of the shape presets, centred on the card
            function shape(key, r, turned) {
                const list = Shapes.radii(key)
                x.beginPath()
                for (let i = 0; i < list.length; i++) {
                    const a = i * full / list.length + (turned || 0)
                    x.lineTo(50 + r * list[i] * Math.sin(a), 50 - r * list[i] * Math.cos(a))
                }
                x.closePath()
            }
            x.fillStyle = c.palette_.container
            if (c.kind === "uv") {
                shape("cookie", 50); x.fill()
                const dots = ["#6dd58c", "#d8c35a", "#e59a4a", "#dd6b5f", "#c75d78", "#9a6fc4"]
                for (let i = 0; i < 6; i++) {
                    const a = (-110 + i * 44) * Math.PI / 180, on = i === c.level
                    const px = 50 - 34 * Math.sin(a), py = 50 + 34 * Math.cos(a)
                    x.globalAlpha = on ? 1 : 0.45
                    x.fillStyle = dots[i]
                    x.beginPath(); x.arc(px, py, on ? 6 : 4, 0, full); x.fill()
                }
                return
            }
            if (c.kind === "pollen") shape("cookie9", 50); else if (c.round) ring(50); else shape("square", 50)
            x.fill()
            x.fillStyle = c.fill
            if (c.kind === "humidity") {
                x.save(); shape("square", 50); x.clip()
                const y = 100 - 100 * grow.value
                x.beginPath(); x.moveTo(0, 100)
                for (let i = 0; i <= 100; i += 2) x.lineTo(i, y + 2 * Math.sin(i / 4.5 + c.phase))
                x.lineTo(100, 100); x.closePath(); x.fill(); x.restore()
            } else if (c.kind === "visibility") {
                shape("clover8", 45 * press.value, spin.value * Math.PI / 180); x.fill()
            } else if (c.kind === "wind") {
                // the arrow points where the wind is going
                shape("arrow", 40 * press.value, (turn.value + spin.value) * Math.PI / 180)
                x.globalAlpha = 0.8; x.fill(); x.globalAlpha = 1
            } else if (c.kind === "pressure" || c.kind === "aqi") {
                const a = 0.75 * Math.PI, sweep = 1.5 * Math.PI
                x.lineWidth = 6; x.lineCap = "round"
                x.strokeStyle = Qt.alpha(c.palette_.text, 0.15)
                x.beginPath(); x.arc(50, 50, 41, a, a + sweep); x.stroke()
                x.strokeStyle = c.kind === "aqi" ? ["#5fcf80", "#e0c341", "#ee9a3c", "#e4605a", "#a866c4", "#a8404f"][c.band] : c.palette_.accent
                x.beginPath(); x.arc(50, 50, 41, a, a + sweep * Math.max(0.001, grow.value)); x.stroke()
            } else if (c.kind === "sun" || c.kind === "moon") {
                const sun = c.kind === "sun", tint = sun ? "#ffd25a" : "#e8e8f4"
                x.strokeStyle = Qt.alpha(c.palette_.text, 0.35); x.lineWidth = 2.5
                x.save()
                x.beginPath(); x.rect(0, 0, 100, 61); x.clip()    // the ground hides all that is below
                // q runs a whole circle: 0..1 is above the horizon, 1..2 is below it
                const q = (((grow.value + orbit.value) % 2) + 2) % 2
                function arc(from, to) {
                    if (to <= from) return
                    x.beginPath(); x.arc(50, 61, 31, Math.PI * (1 + from), Math.PI * (1 + to)); x.stroke()
                }
                // the line stops at the icon's centre, so the icon always covers its end
                arc(0, 1)
                x.strokeStyle = sun ? "#f2b84b" : "#c9c9d4"; x.lineWidth = 6; x.lineCap = sun ? "round" : "butt"
                x.globalAlpha = q <= 1 ? 1 : Math.max(0, 1 - (q - 1) * 3)    // the trail fades after setting
                arc(0, Math.min(q, 1))
                x.globalAlpha = 1
                const px = 50 - 31 * Math.cos(Math.PI * q), py = 61 - 31 * Math.sin(Math.PI * q)
                // glow: weaker under cloud, none for the moon in daylight, and it
                // shrinks near the horizon so the ground never slices it
                const clear = 1 - 0.75 * Math.max(0, Math.min(100, c.cloud)) / 100
                const reach = Math.min(10 + 4 * clear + 3 * bloom.value, 61 - py)
                if (reach > 3 && (sun || !c.daytime)) {
                    const glow = x.createRadialGradient(px, py, 2, px, py, reach)
                    glow.addColorStop(0, Qt.alpha(tint, 0.8 * clear))
                    glow.addColorStop(1, Qt.alpha(tint, 0))
                    x.fillStyle = glow
                    x.beginPath(); x.arc(px, py, reach, 0, full); x.fill()
                }
                x.save()
                x.translate(px, py)
                const big = 0.78 + 0.16 * bloom.value
                x.scale(big, big)
                x.fillStyle = tint; x.strokeStyle = tint
                if (sun) {
                    x.rotate(orbit.value * Math.PI)    // rays roll as it travels
                    x.beginPath(); x.arc(0, 0, 5, 0, full); x.fill()
                    x.lineWidth = 1.8
                    x.beginPath()
                    for (let i = 0; i < 8; i++) {
                        const a = i * full / 8
                        x.moveTo(6.8 * Math.cos(a), 6.8 * Math.sin(a))
                        x.lineTo(9 * Math.cos(a), 9 * Math.sin(a))
                    }
                    x.stroke()
                } else {
                    // four shapes: crescent, half, gibbous and full
                    const lit = (1 - Math.cos(full * Moon.phase(c.d.at))) / 2
                    // a solid sphere under the lit part keeps the line from showing through any phase
                    x.fillStyle = Qt.tint(c.palette_.container, Qt.alpha("#8c8ca6", 0.45))
                    x.beginPath(); x.arc(0, 0, 7.8, 0, full); x.fill()
                    x.fillStyle = tint
                    x.rotate(-0.5 * Math.cos(Math.PI * q))    // leans gently with the arc, with no jumps
                    x.beginPath()
                    if (lit > 0.96) x.arc(0, 0, 7.8, 0, full)
                    else {
                        const bulge = lit < 0.35 ? 0.42 : lit < 0.65 ? 0 : -0.55
                        x.arc(0, 0, 7.8, -Math.PI / 2, Math.PI / 2, false)
                        for (let i = 1; i < 16; i++) {
                            const a = Math.PI / 2 - i * Math.PI / 16
                            x.lineTo(bulge * 7.8 * Math.cos(a), 7.8 * Math.sin(a))
                        }
                    }
                    x.closePath(); x.fill()
                }
                x.restore()
                x.restore()
                // the horizon goes on last, wide enough to cover the icon where it is cut
                x.strokeStyle = Qt.alpha(c.palette_.text, 0.55); x.lineWidth = 2.5; x.lineCap = "round"
                x.beginPath(); x.moveTo(10, 61.5); x.lineTo(90, 61.5); x.stroke()
            }
        }
    }

    component T: Text {
        anchors.horizontalCenter: parent.horizontalCenter
        width: c.size * 0.64
        horizontalAlignment: Text.AlignHCenter
        font.family: c.weather.textFont
        font.weight: Font.Bold
        font.pixelSize: Math.max(1, c.size * 0.095)
        fontSizeMode: Text.HorizontalFit
        minimumPixelSize: 1
        textFormat: Text.PlainText
        color: c.palette_.text
    }
    Row {
        z: 100
        anchors.horizontalCenter: parent.horizontalCenter
        y: c.size * (c.kind === "sun" || c.kind === "moon" ? 0.13 : c.meter ? 0.27 : 0.19)
        spacing: c.size * (c.meter ? 0.02 : 0.025)
        Canvas {
            id: cardIcon
            z: 100
            readonly property int sz: Math.max(12, Math.round(c.size * (c.meter ? 0.095 : 0.10)))
            width: sz; height: sz
            anchors.verticalCenter: parent.verticalCenter
            antialiasing: true
            property string iconKind: c.kind
            property color ink: c.palette_.text
            onIconKindChanged: requestPaint()
            onInkChanged: requestPaint()
            onWidthChanged: requestPaint()
            onHeightChanged: requestPaint()
            Component.onCompleted: requestPaint()
            onPaint: {
                if (width <= 0 || height <= 0 || !iconKind) return
                const x = getContext("2d"), full = 2 * Math.PI
                x.reset()
                x.clearRect(0, 0, width, height)
                x.scale(width / 24, height / 24)
                x.strokeStyle = ink
                x.fillStyle = ink
                x.lineWidth = 2.1
                x.lineCap = "round"
                x.lineJoin = "round"
                function dot(cx, cy, r) { x.beginPath(); x.arc(cx, cy, r, 0, full); x.fill() }
                switch (iconKind) {
                case "aqi":
                    x.beginPath()
                    x.moveTo(2.5, 7.5); x.lineTo(13.5, 7.5); x.arc(13.5, 4.75, 2.75, Math.PI / 2, -Math.PI, true)
                    x.moveTo(2.5, 12); x.lineTo(18, 12); x.arc(18, 14.75, 2.75, -Math.PI / 2, Math.PI, false)
                    x.moveTo(2.5, 16.5); x.lineTo(9.5, 16.5); x.arc(9.5, 19, 2.5, -Math.PI / 2, Math.PI, false)
                    x.stroke()
                    break
                case "humidity":
                    x.beginPath()
                    x.moveTo(12, 2.5)
                    x.bezierCurveTo(7.5, 7.5, 4.5, 11.2, 4.5, 14.6)
                    x.arc(12, 14.6, 7.5, Math.PI, 0, true)
                    x.bezierCurveTo(19.5, 11.2, 16.5, 7.5, 12, 2.5)
                    x.closePath(); x.stroke()
                    x.beginPath(); x.moveTo(9.5, 16.8); x.lineTo(14.5, 11.8); x.stroke()
                    dot(9.6, 12.1, 1.15); dot(14.4, 16.5, 1.15)
                    break
                case "moon":
                    x.beginPath()
                    x.arc(11.5, 12.5, 8.2, 0.1316, -1.7024, false)
                    x.arc(15.8, 8.2, 6.6, -2.5227, 0.9519, true)
                    x.closePath(); x.stroke()
                    x.beginPath(); x.moveTo(17.5, 3); x.lineTo(17.5, 7.5); x.moveTo(15.25, 5.25); x.lineTo(19.75, 5.25); x.stroke()
                    break
                case "pollen":
                    x.beginPath(); x.arc(12, 12, 2.5, 0, full); x.stroke()
                    for (const pt of [[12, 4.6], [12, 19.4], [4.6, 12], [19.4, 12]]) {
                        x.beginPath(); x.arc(pt[0], pt[1], 2.1, 0, full); x.stroke()
                    }
                    break
                case "precipitation":
                    x.beginPath()
                    x.moveTo(7.5, 14); x.lineTo(6.8, 14)
                    x.bezierCurveTo(3.8, 14, 2.5, 11.8, 2.5, 9.8)
                    x.bezierCurveTo(2.5, 7.4, 4.6, 5.8, 6.8, 6.2)
                    x.bezierCurveTo(7.8, 3.6, 10.2, 2.5, 12.5, 2.5)
                    x.bezierCurveTo(15.8, 2.5, 18.2, 5.0, 18.5, 7.6)
                    x.bezierCurveTo(20.5, 7.9, 21.5, 9.5, 21.5, 11.2)
                    x.bezierCurveTo(21.5, 12.8, 20.1, 14, 17.8, 14)
                    x.lineTo(17.2, 14); x.stroke()
                    x.beginPath()
                    x.moveTo(12, 12.8)
                    x.bezierCurveTo(9.9, 15.4, 8.8, 17.0, 8.8, 18.4)
                    x.arc(12, 18.4, 3.2, Math.PI, 0, true)
                    x.bezierCurveTo(15.2, 17.0, 14.1, 15.4, 12, 12.8)
                    x.closePath(); x.stroke()
                    break
                case "pressure":
                    x.beginPath(); x.arc(12, 12, 9, 0, full); x.stroke()
                    x.beginPath(); x.moveTo(12, 13.5); x.lineTo(16, 8.5); x.stroke()
                    dot(12, 13.5, 1.8)
                    dot(6.8, 12, 1.15); dot(12, 6.8, 1.15); dot(17.2, 12, 1.15)
                    break
                case "sun":
                    x.beginPath(); x.arc(12, 12, 4, 0, full); x.stroke()
                    x.beginPath()
                    for (let i = 0; i < 8; i++) {
                        const a = i * Math.PI / 4
                        x.moveTo(12 + 7.4 * Math.cos(a), 12 + 7.4 * Math.sin(a))
                        x.lineTo(12 + 10.2 * Math.cos(a), 12 + 10.2 * Math.sin(a))
                    }
                    x.stroke()
                    break
                case "uv":
                    x.beginPath()
                    x.arc(12, 10.9, 4.6, Math.PI * 0.72, Math.PI * 2.28, false)
                    x.lineTo(14.3, 17.1); x.lineTo(9.7, 17.1); x.closePath(); x.stroke()
                    x.beginPath(); x.moveTo(9.5, 20.6); x.lineTo(14.5, 20.6)
                    for (const deg of [-180, -135, -90, -45, 0]) {
                        const a = deg * Math.PI / 180
                        x.moveTo(12 + 7.4 * Math.cos(a), 10.9 + 7.4 * Math.sin(a))
                        x.lineTo(12 + 9.8 * Math.cos(a), 10.9 + 9.8 * Math.sin(a))
                    }
                    x.stroke()
                    break
                case "visibility":
                    x.beginPath()
                    x.moveTo(2, 12); x.quadraticCurveTo(12, 2.5, 22, 12); x.quadraticCurveTo(12, 21.5, 2, 12)
                    x.closePath(); x.stroke()
                    dot(12, 12, 2.5)
                    break
                case "wind":
                    dot(12, 12, 1.5)
                    for (let i = 0; i < 4; i++) {
                        x.save(); x.translate(12, 12); x.rotate(i * Math.PI / 2)
                        x.beginPath()
                        x.moveTo(0, -1.6)
                        x.quadraticCurveTo(-4.5, -5.5, 0, -9.2)
                        x.quadraticCurveTo(4.2, -9.2, 2.2, -4.5)
                        x.stroke(); x.restore()
                    }
                    break
                }
            }
        }
        Text {
            id: title
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, c.size * (c.meter ? 0.36 : 0.52))
            font.family: c.weather.textFont
            font.weight: Font.Bold
            font.pixelSize: Math.max(1, c.size * (c.meter ? 0.08 : 0.09))
            fontSizeMode: Text.HorizontalFit
            minimumPixelSize: 1
            textFormat: Text.PlainText
            color: c.palette_.text
            text: c.info[0]
        }
    }
    T {
        y: c.size * (c.meter ? 0.40 : 0.37)
        width: c.size * (c.meter ? 0.56 : 0.64)
        font.family: c.weather.numberFont
        font.pixelSize: Math.max(1, c.size * (c.meter ? 0.21 : 0.23))
        text: c.info[1] + c.info[2]
    }
    Repeater {
        model: c.times.length
        Text {
            required property int index
            x: c.size * (index ? 0.71 : 0.29) - width / 2
            y: c.size * 0.69
            text: c.times[index] ?? ""
            textFormat: Text.PlainText
            color: c.palette_.text
            font.family: c.weather.textFont
            font.weight: Font.Bold
            font.pixelSize: Math.max(1, c.size * 0.095)
        }
    }
    T {
        y: c.size * (c.kind === "moon" ? 0.80 : c.meter ? 0.64 : 0.67)
        width: c.size * (c.meter ? 0.44 : 0.64)
        font.pixelSize: Math.max(1, c.size * (c.meter ? 0.085 : 0.095))
        text: c.info[3]
    }

    property bool held: false    // pressed, as reported by a scrolling list on top
    function poke() { if (springy) spin.target += kind === "wind" ? 360 : 90 }

    MouseArea {
        id: touch; anchors.fill: parent; hoverEnabled: true
        onContainsMouseChanged: {
            if (!c.sky || !M3Motion.animationsEnabled) return
            // in: one full lap. out early: glide to the way home nearest to where it is heading
            const w = Math.sqrt(orbit.stiffness)
            orbit.target = containsMouse ? orbit.target + 2 : 2 * Math.round((orbit.value + orbit.velocity / w) / 2)
            // brake just enough that it cannot run past home and swing back
            const left = orbit.target - orbit.value
            if (orbit.velocity * left > 0 && Math.abs(orbit.velocity) > w * Math.abs(left)) orbit.velocity = w * left
        }
        onClicked: c.poke()
    }
}
