import QtQuick
import "../m3"
import "../weather.js" as Weather

Item {
    id: root
    required property var weather
    required property var palette_

    readonly property var data_: weather.forecast
    // compact below this size; otherwise design units of 620 x 574
    // stretched sideways: the header keeps the left, cards or days fill the rest
    readonly property bool side: width >= height * 2.1
    readonly property bool compact: side || Math.min(width / 620, height / 574) < 0.46
    readonly property real headerWidth: side ? 400 : w
    readonly property bool flip: !!weather.cfg.flipLayout
    readonly property real headerX: side && flip ? w - 400 : 0
    readonly property real s: Math.max(0.01, compact ? Math.min(width / 400, height / 360) : Math.min(width / 620, height / 574))
    readonly property real w: width / s
    readonly property real h: height / s
    readonly property int hourCount: data_ ? Math.max(1, Math.min(data_.hours.length, Math.floor((w - 56) / 90))) : 0
    readonly property bool showCards: weather.cfg.lowerSection === 1
    readonly property bool hasPollen: ["alder", "birch", "grass", "mugwort", "olive", "ragweed"].some(k => weather.air && weather.air[k + "_pollen"] != null)
    readonly property var cards: weather.cfg.cards.split(",").filter(k => k && (k !== "pollen" || hasPollen))
    readonly property bool lower: !compact && h - 578 >= (showCards ? 190 : 84)
    // 2. hiding the place name lifts the header into its space
    readonly property bool showPlace: weather.cfg.showLocation || weather.errorText !== ""
    readonly property real lift: showPlace ? 0 : compact ? 38 : 36
    // long and thin: the lower section sits right under the header
    readonly property real tallTop: 356 - lift
    readonly property bool tall: compact && h - tallTop >= 150
    readonly property bool tiny: tall && width < 180    // pixels: the thinnest layout
    readonly property real dayRow: tiny ? 112 : 68
    readonly property int dayCount: data_ && (lower || tall) && weather.cfg.lowerSection === 0
        ? Math.max(0, Math.min(data_.days.length, Math.floor((h - (tall ? tallTop + 36 : 594)) / dayRow))) : 0

    property bool live: false
    property int stage: 0
    Timer { interval: 250; running: true; onTriggered: root.live = true }
    // contents arrive from the side, one group after another
    Timer { interval: 60; repeat: true; running: root.stage < 3; onTriggered: root.stage++ }

    // a line of text that springs between the two layouts
    component Line: M3Box {
        id: line
        token: "defaultSpatial"
        property real base: 0          // baseline, design units
        property real px: 30
        property real size: 30
        property real span: 100
        property bool alignRight: false
        property bool mirror: root.flip && !root.compact
        property alias text: label.text
        property color color: root.palette_.text
        property string family: root.weather.textFont
        live: root.live
        tx: (mirror ? root.headerWidth - px - span : px) * root.s; ty: (base - size) * root.s
        tw: span * root.s; th: size * 1.3 * root.s
        Text {
            id: label
            anchors.fill: parent
            font.family: line.family
            font.weight: Font.Bold
            font.pixelSize: Math.max(1, line.height / 1.3)
            fontSizeMode: Text.HorizontalFit
            minimumPixelSize: 1
            horizontalAlignment: line.alignRight !== line.mirror ? Text.AlignRight : Text.AlignLeft
            verticalAlignment: Text.AlignVCenter
            elide: Text.ElideRight
            textFormat: Text.PlainText
            color: line.color
        }
    }

    Rectangle {
        id: card
        anchors.fill: parent
        radius: 40 * root.s
        color: root.palette_.surface
        clip: true

        Item {
            z: 1
            width: parent.width; height: parent.height
            x: (root.headerX - (1 - inTop.value) * 60) * root.s
            opacity: Math.max(0, Math.min(1, inTop.value))
            M3Slide { id: inTop; shown: root.stage > 0 }

            Line {
                show: root.showPlace
                base: root.compact ? 62 : 66; size: root.compact ? 36 : 36; span: root.headerWidth - 60
                color: root.palette_.subText
                text: !root.weather.errorText ? root.weather.placeName
                      : root.weather.cfg.showLocation ? root.weather.placeName + " · " + root.weather.errorText : root.weather.errorText
            }
            M3Box {
                z: 100
                live: root.live
                token: "fastSpatial"
                tx: (root.flip ? root.headerWidth - 30 - (root.compact ? 140 : 66) : 30) * root.s; ty: ((root.compact ? 90 : 99) - root.lift) * root.s
                tw: (root.compact ? 140 : 66) * root.s; th: tw
                WeatherIcon {
                    anchors.fill: parent
                    sample: root.data_?.now ?? null
                    dark: root.palette_.dark
                    custom: root.weather.customIcons
                }
            }
            Line {
                show: !root.compact
                px: 118; base: 148 - root.lift; size: 46; span: Math.max(60, root.w - 430)
                text: root.data_ ? Weather.condition(root.data_.now.code, root.data_.now.isDay)
                                 : (root.weather.errorText ? "No data" : "Loading…")
            }
            Line {
                base: (root.compact ? 283 : 220) - root.lift; size: root.compact ? 40 : 44
                span: root.compact ? root.headerWidth - 60 : root.headerWidth - 330
                text: "Feels like " + root.weather.formatTemp(root.data_?.now.feels)
            }
            Line {
                base: (root.compact ? 332 : 293) - root.lift; size: root.compact ? 36 : 42; span: 250
                text: "↑" + root.weather.formatTemp(root.data_?.high) + "  ↓" + root.weather.formatTemp(root.data_?.low)
            }
            Line {
                alignRight: !root.flip; mirror: false; family: root.weather.numberFont
                span: root.compact ? 200 : 290
                px: root.flip ? 30 : root.headerWidth - 30 - span
                base: (root.compact ? 215 : 257) - root.lift; size: root.compact ? 120 : 150
                text: root.weather.formatTemp(root.data_?.now.temp)
            }
        }

        Item {
            width: parent.width; height: parent.height
            x: -(1 - inMid.value) * 60 * root.s
            opacity: Math.max(0, Math.min(1, inMid.value))
            M3Slide { id: inMid; shown: root.stage > 1 }

            M3Box {
                id: hourly
                live: root.live
                show: !root.compact
                tx: 20 * root.s; ty: 333 * root.s
                tw: (root.w - 40) * root.s
                th: (root.lower ? 209 : root.h - 353) * root.s
                readonly property real k: Math.max(0.001, width / Math.max(1, root.w - 40))
                Rectangle { anchors.fill: parent; radius: 28 * hourly.k; color: root.palette_.container }
                Repeater {
                    model: root.data_ ? root.data_.hours.length : 0
                    Item {
                        id: hour
                        required property int index
                        readonly property var modelData: root.data_.hours[index]
                        visible: index < root.hourCount
                        x: 8 * hourly.k + index * width
                        y: (hourly.height - height) / 2
                        width: (hourly.width - 16 * hourly.k) / Math.max(1, root.hourCount)
                        height: 209 * hourly.k
                        Label {
                            width: parent.width; line: 51 * hourly.k; size: 33 * hourly.k
                            horizontalAlignment: Text.AlignHCenter
                            font.family: root.weather.numberFont
                            font.weight: Font.Bold
                            color: hour.index === 0 ? root.palette_.text : root.palette_.subText
                            text: root.weather.formatTemp(hour.modelData.temp)
                        }
                        WeatherIcon {
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: 86 * hourly.k; width: 50 * hourly.k; height: width
                            scale: hourIcon.value / hourly.k
                            M3Spring { id: hourIcon; token: "fastSpatial"; target: hourly.k; immediate: !root.live; epsilon: 0.001 }
                            sample: hour.modelData
                            dark: root.palette_.dark
                            custom: root.weather.customIcons
                        }
                        Label {
                            width: parent.width; line: 188 * hourly.k; size: 31 * hourly.k
                            horizontalAlignment: Text.AlignHCenter
                            font.family: root.weather.textFont
                            font.weight: Font.Bold
                            color: hour.index === 0 ? root.palette_.text : root.palette_.subText
                            text: hour.index === 0 ? "Now" : Weather.hourLabel(hour.modelData.time)
                        }
                    }
                }
            }
        }

        Item {
            width: parent.width; height: parent.height
            x: -(1 - inLow.value) * 60 * root.s
            opacity: Math.max(0, Math.min(1, inLow.value))
            M3Slide { id: inLow; shown: root.stage > 2 }

            M3Box {
                id: daily
                live: root.live
                show: root.dayCount > 0
                tx: 20 * root.s; ty: (root.tall ? root.tallTop : 558) * root.s
                tw: (root.w - 40) * root.s; th: (root.h - (root.tall ? root.tallTop + 20 : 578)) * root.s
                readonly property real k: Math.max(0.001, width / Math.max(1, root.w - 40))
                Rectangle { anchors.fill: parent; radius: 28 * daily.k; color: root.palette_.container }
                TactileScroll {
                    id: days
                    anchors.fill: parent
                    anchors.topMargin: 8 * daily.k; anchors.bottomMargin: 8 * daily.k
                    step: height / Math.max(1, root.dayCount)
                    contentHeight: root.tall && root.data_ ? root.data_.days.length * step : height
                    Repeater {
                        model: root.data_ ? root.data_.days.length : 0
                        Item {
                            id: day
                            required property int index
                            readonly property var modelData: root.data_.days[index]
                            visible: root.tall || index < root.dayCount
                            y: index * height
                                                    M3Spring { id: dayIcon; token: "fastSpatial"; target: daily.k; immediate: !root.live; epsilon: 0.001 }
                            width: daily.width
                            height: days.height / Math.max(1, root.dayCount)
                            Label {
                                x: (root.tiny ? 14 : 24) * daily.k; line: day.height / 2 + 12 * daily.k
                                size: (root.tiny ? 36 : 32) * daily.k
                                font.family: root.weather.textFont
                                font.weight: Font.Bold
                                color: root.palette_.text
                                text: root.tall ? Weather.dayName(day.modelData.date).slice(0, 3)
                                                : Weather.dayName(day.modelData.date)
                            }
                            WeatherIcon {
                                scale: dayIcon.value / daily.k
                                x: root.tiny ? day.width - width - 10 * daily.k
                                             : root.flip ? day.width - width - 24 * daily.k
                                                    : day.width * (root.tall ? 0.36 : 0.5) - width / 2
                                anchors.verticalCenter: parent.verticalCenter
                                width: root.tiny ? 104 * daily.k : 48 * daily.k
                                height: width
                                sample: day.modelData
                                dark: root.palette_.dark
                                custom: root.weather.customIcons
                            }
                            Label {
                                visible: !root.tiny
                                width: root.tall ? Math.min(implicitWidth, day.width - 184 * daily.k) : implicitWidth
                                fontSizeMode: Text.HorizontalFit; minimumPixelSize: 1
                                x: day.width - width - (root.flip ? 92 : 24) * daily.k; line: day.height / 2 + 11 * daily.k; size: 34 * daily.k
                                font.family: root.weather.numberFont
                                font.weight: Font.Bold
                                color: root.palette_.text
                                text: "↑" + root.weather.formatTemp(day.modelData.high) + "  ↓" + root.weather.formatTemp(day.modelData.low)
                            }
                            // thinnest: small high and low stacked between the day and the icon
                            Repeater {
                                model: root.tiny ? 2 : 0
                                Text {
                                    required property int index
                                    x: day.width - 222 * daily.k
                                    y: day.height / 2 + (index ? 0 : -48) * daily.k
                                    width: 104 * daily.k; height: 48 * daily.k
                                    horizontalAlignment: Text.AlignHCenter
                                    verticalAlignment: Text.AlignVCenter
                                    font.family: root.weather.numberFont
                                    font.weight: Font.Bold
                                    font.pixelSize: Math.max(1, Math.round(38 * daily.k))
                                    fontSizeMode: Text.Fit; minimumPixelSize: 1
                                    textFormat: Text.PlainText
                                    color: index ? root.palette_.subText : root.palette_.text
                                    text: (index ? "↓" : "↑") + root.weather.formatTemp(index ? day.modelData.low : day.modelData.high)
                                }
                            }
                        }
                    }
                }
            }

            // days as columns, for the stretched shape
            M3Box {
                id: strip
                live: root.live
                show: root.side && root.weather.cfg.lowerSection === 0 && root.data_ !== null
                tx: (root.flip ? 20 : 400) * root.s; ty: 20 * root.s
                tw: (root.w - 420) * root.s; th: (root.h - 40) * root.s
                readonly property real k: Math.max(0.001, height / 320)
                readonly property int count: root.data_ ? Math.max(1, Math.min(root.data_.days.length, Math.floor(width / (130 * k)))) : 1
                Rectangle { anchors.fill: parent; radius: 28 * strip.k; color: root.palette_.container }
                Repeater {
                    model: root.data_ ? root.data_.days.length : 0
                    Item {
                        id: column
                        required property int index
                        readonly property var modelData: root.data_.days[index]
                        visible: index < strip.count
                        x: index * width
                        width: strip.width / strip.count; height: strip.height
                        M3Spring { id: columnIcon; token: "fastSpatial"; target: strip.k; immediate: !root.live; epsilon: 0.001 }
                        Label {
                            width: parent.width; line: 66 * strip.k; size: 40 * strip.k
                            horizontalAlignment: Text.AlignHCenter
                            font.family: root.weather.textFont; font.weight: Font.Bold
                            color: root.palette_.text
                            text: Weather.dayName(column.modelData.date).slice(0, 3)
                        }
                        WeatherIcon {
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: 92 * strip.k; width: 96 * strip.k; height: width
                            scale: columnIcon.value / strip.k
                            sample: column.modelData
                            dark: root.palette_.dark
                            custom: root.weather.customIcons
                        }
                        Label {
                            width: parent.width; line: 240 * strip.k; size: 40 * strip.k
                            horizontalAlignment: Text.AlignHCenter
                            font.family: root.weather.numberFont; font.weight: Font.Bold
                            color: root.palette_.text
                            text: "↑" + root.weather.formatTemp(column.modelData.high)
                        }
                        Label {
                            width: parent.width; line: 288 * strip.k; size: 40 * strip.k
                            horizontalAlignment: Text.AlignHCenter
                            font.family: root.weather.numberFont; font.weight: Font.Bold
                            color: root.palette_.subText
                            text: "↓" + root.weather.formatTemp(column.modelData.low)
                        }
                    }
                }
            }

            M3Box {
                id: deck
                live: root.live
                show: (root.lower || root.tall || root.side) && root.showCards && root.data_ !== null
                tx: (root.side && !root.flip ? 400 : 20) * root.s; ty: (root.side ? 20 : root.tall ? root.tallTop : 558) * root.s
                tw: (root.w - (root.side ? 420 : 40)) * root.s
                th: (root.h - (root.side ? 40 : root.tall ? root.tallTop + 20 : 578)) * root.s
                TactileScroll {
                    id: flick
                    horizontal: root.side
                    contentWidth: root.side ? Math.max(width, grid.width) : width
                    anchors.fill: parent
                    // thin: whole cards per screen, so none peeks in underneath
                    readonly property int perPage: Math.max(1, Math.floor((height + 16 * root.s) / (cell + 16 * root.s)))
                    readonly property real rowGap: root.tall ? Math.max(gap, height / perPage - cell) : gap
                    contentHeight: root.tall ? Math.max(height, (root.cards.length - perPage) * step + height) : grid.height
                    step: cell + (root.side ? gap : rowGap)
                    readonly property real gap: 16 * root.s
                    readonly property int columns: root.side ? Math.max(1, root.cards.length) : root.tall ? 1 : Math.max(2, Math.floor(width / (270 * root.s)))
                    readonly property real cell: root.side ? Math.max(1, Math.min(height, width)) : root.tall ? Math.max(1, Math.min(width, height)) : Math.max(1, Math.min((width - gap * (columns - 1)) / columns, Math.max(height, 190 * root.s)))
                    Grid {
                        id: grid
                        anchors.horizontalCenter: parent.horizontalCenter
                        // Always bind y. At startup the size is 0x0, which counts as "side", and
                        // dropping a vertical anchor later would leave the grid stuck at its old offset.
                        y: root.side ? Math.max(0, (flick.height - height) / 2) : 0
                        columns: flick.columns
                        rowSpacing: flick.rowGap
                        columnSpacing: flick.gap
                        Repeater {
                            model: root.data_ && root.showCards ? root.cards : []
                            DetailCard {
                                required property string modelData
                                kind: modelData
                                size: flick.cell
                                weather: root.weather
                                palette_: root.palette_
                            }
                        }
                    }
                }
            }
        }
    }
}
