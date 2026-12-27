import QtQuick
import "../m3"
import "../shapes.js" as Shapes
import "../weather.js" as Weather

// A fat capsule: icon badge, place and weather, today's range, temperature
Item {
    id: root
    required property var weather
    required property var palette_
    readonly property var data_: weather.forecast
    // short bars drop the high and low
    readonly property bool compact: width / Math.max(1, height) < 3.2
    readonly property real s: Math.max(0.01, Math.min(height / 100, width / (compact ? 300 : 390)))
    readonly property real w: stage.width / s    // design units across, mid-motion too
    property bool live: false
    readonly property bool flip: !!weather.cfg.flipLayout
    Timer { interval: 250; running: true; onTriggered: root.live = true }

    // Laid out at the final size; springs carry the length and scale there.
    M3Spring { id: barLength; token: "defaultSpatial"; target: root.width; immediate: !root.live; epsilon: 0.1;}
    M3Spring { id: sizeShape; token: "defaultSpatial"; target: root.s; immediate: !root.live; epsilon: 0.0005;}
    M3Spring { id: sizeIcon; token: "fastSpatial"; target: root.s; immediate: !root.live; epsilon: 0.0005;}
    M3Spring { id: sizeText; token: "defaultSpatial"; target: root.s; immediate: !root.live; epsilon: 0.0005;}
    readonly property real grow: Math.max(0.01, sizeShape.value) / s
    readonly property real iconLead: sizeIcon.value / Math.max(0.01, sizeShape.value)
    readonly property real textFollow: sizeText.value / Math.max(0.01, sizeShape.value)
    // 0 = icon on the left, 1 = icon on the right. The bounce is capped to keep things inside the capsule.
    M3Spring { id: side; target: root.flip ? 1 : 0; immediate: !root.live; damping: Math.max(0.75, M3Motion.spatialDamping(0.8)) }

    component Line: Item {
        id: line
        property real px: 0
        property real mid: 0
        property real size: 20
        property real span: 100
        property bool show: true
        property bool alignRight: false
        property alias text: label.text
        property color color: root.palette_.text
        property string family: root.weather.textFont
        property bool live: root.live

        // live horizontal/box bounds so text never lags or glides outside the bar;
        // mid/size still spring gently inside the capsule when toggling settings
        x: (px + (root.w - 2 * px - span) * side.value) * root.s
        y: (midS.value - sizeS.value * 0.65) * root.s
        width: Math.max(0, span * root.s)
        height: Math.max(0, sizeS.value * 1.3 * root.s)
        opacity: Math.max(0, Math.min(1, sf.value))
        visible: opacity > 0.01
        transformOrigin: alignRight !== root.flip ? Item.Right : Item.Left
        scale: root.textFollow

        M3Spring { id: midS; token: "defaultSpatial"; target: line.mid; epsilon: 0.1; immediate: !line.live;}
        M3Spring { id: sizeS; token: "defaultSpatial"; target: line.size; epsilon: 0.1; immediate: !line.live;}
        M3Spring { id: sf; token: "defaultEffects"; target: line.show ? 1 : 0; immediate: !line.live;}
        Text {
            id: label
            width: parent.width; height: parent.height
            // slide across the box during a flip, so the alignment never jumps
            x: Math.max(0, width - contentWidth) * (line.alignRight ? 1 - side.value : side.value)
            font.family: line.family
            font.weight: Font.Bold
            font.pixelSize: Math.max(1, line.height / 1.3)
            fontSizeMode: Text.HorizontalFit
            minimumPixelSize: Math.max(1, Math.round(line.height / 2))
            elide: Text.ElideRight
            horizontalAlignment: Text.AlignLeft
            verticalAlignment: Text.AlignVCenter
            textFormat: Text.PlainText
            color: line.color
        }
    }

    Item {
        id: stage
        width: Math.max(0, barLength.value) / root.grow
        height: 100 * root.s
        scale: root.grow
        transformOrigin: Item.Left
        anchors.verticalCenter: parent.verticalCenter

        Rectangle { anchors.fill: parent; radius: height / 2; color: root.palette_.surface }

        Item {
            anchors.fill: parent
            Canvas {
                x: 10 * root.s + (stage.width - 100 * root.s) * side.value; y: 10 * root.s
                // click: the badge presses in and turns a quarter; the icon stays upright
                rotation: spin.value
                scale: squash.value * root.iconLead
                M3Spring { id: spin; token: "defaultSpatial"; epsilon: 0.05;}
                M3Spring { id: squash; token: "fastSpatial"; target: tap.pressed ? 0.92 : 1;}
                width: 80 * root.s; height: width
                property color fill: root.palette_.container
                onFillChanged: requestPaint()
                onWidthChanged: requestPaint()
                onPaint: {
                    const c = getContext("2d"), list = Shapes.radii("clover8"), m = width / 2
                    c.reset()
                    c.beginPath()
                    for (let i = 0; i < list.length; i++) {
                        const a = i * 2 * Math.PI / list.length
                        c.lineTo(m + m * list[i] * Math.sin(a), m - m * list[i] * Math.cos(a))
                    }
                    c.closePath()
                    c.fillStyle = fill
                    c.fill()
                }
            }
            WeatherIcon {
                z: 100
                x: 24 * root.s + (stage.width - 100 * root.s) * side.value; y: 24 * root.s
                width: 52 * root.s; height: width
                scale: root.iconLead
                sample: root.data_?.now ?? null
                dark: root.palette_.dark
                custom: root.weather.customIcons
            }
            Line {
                readonly property bool words: root.weather.cfg.barShowCondition || root.weather.errorText !== ""
                show: root.weather.cfg.showLocation
                px: 102; mid: words ? 36 : 50; size: words ? 22 : 26; span: root.w - (root.compact ? 222 : 286)
                text: root.weather.placeName
            }
            Line {
                show: root.weather.cfg.barShowCondition || root.weather.errorText !== ""
                px: 102; mid: root.weather.cfg.showLocation ? 66 : 50; size: root.weather.cfg.showLocation ? 18 : 25; span: root.w - (root.compact ? 222 : 286)
                color: root.palette_.subText
                text: root.weather.errorText ? root.weather.errorText
                      : root.data_ ? Weather.condition(root.data_.now.code, root.data_.now.isDay) : "Loading…"
            }
            Line {
                show: !root.compact
                px: root.w - 176; mid: 36; size: 20; span: 58; alignRight: true
                family: root.weather.numberFont
                text: "↑" + root.weather.formatTemp(root.data_?.high)
            }
            Line {
                show: !root.compact
                px: root.w - 176; mid: 66; size: 20; span: 58; alignRight: true
                family: root.weather.numberFont
                color: root.palette_.subText
                text: "↓" + root.weather.formatTemp(root.data_?.low)
            }
            Line {
                px: root.w - 114; mid: 50; size: 54; span: 92; alignRight: true
                family: root.weather.numberFont
                text: root.weather.formatTemp(root.data_?.now.temp)
            }
        }
        MouseArea {
            id: tap
            anchors.fill: parent
            onClicked: spin.target += 90
        }
    }
}
