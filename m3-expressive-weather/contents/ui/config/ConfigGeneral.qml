import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import QtQuick.Dialogs
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM
import org.kde.kquickcontrols as KQ

KCM.SimpleKCM {
    id: page
    property alias cfg_widgetSize: styleBox.currentIndex
    property alias cfg_location: locationField.text
    property alias cfg_temperatureUnit: unitBox.currentIndex
    property alias cfg_pressureUnit: pressureBox.currentIndex
    property alias cfg_lowerSection: lowerBox.currentIndex
    property string cfg_textFont
    property string cfg_numberFont
    property int cfg_bounciness
    property int cfg_pillAngle
    property int cfg_pillNumberSize
    property int cfg_pillNumberX
    property int cfg_pillNumberY
    property int cfg_pillIconSize
    property int cfg_pillIconX
    property int cfg_pillIconY
    property string cfg_cards
    property string cfg_cardOrder
    property bool cfg_showLocation
    property bool cfg_flipLayout
    property bool cfg_barShowCondition
    property alias cfg_aqiScale: aqiBox.currentIndex
    property string cfg_pillShape
    property string cfg_pillImage
    property bool cfg_pillShowNumber
    property bool cfg_pillShowIcon
    property bool cfg_pillShowCondition
    property int cfg_pillConditionX
    property int cfg_pillConditionY
    property int cfg_pillConditionSize
    property int cfg_pillConditionTilt
    property bool cfg_pillShowDate
    property string cfg_pillDateFormat
    property int cfg_pillDateX
    property int cfg_pillDateY
    property int cfg_pillDateSize
    property int cfg_pillDateTilt
    property bool cfg_pillShowHighLow
    property int cfg_pillHighLowLayout
    property int cfg_pillHighLowX
    property int cfg_pillHighLowY
    property int cfg_pillHighLowSize
    property int cfg_pillHighLowGap
    property string cfg_colorMode
    property string cfg_shade
    property string cfg_customFace
    property string cfg_customAccent
    property string cfg_customText

    readonly property bool pill: styleBox.currentIndex === 0
    readonly property bool square: styleBox.currentIndex === 1
    readonly property bool bar: styleBox.currentIndex === 2
    readonly property var bundled: ["Google Sans 17pt", "Google Sans Flex 9pt"]
    readonly property var families: bundled.concat(Qt.fontFamilies().filter(f => bundled.indexOf(f) < 0))

    component FontBox: QQC2.ComboBox {
        property string key
        model: page.families
        currentIndex: Math.max(0, page.families.indexOf(page[key]))
        onActivated: page[key] = currentText
    }
    component Num: RowLayout {
        id: num
        property string key
        property alias from: spin.from
        property alias to: spin.to
        property alias stepSize: spin.stepSize
        // positions are stored as 0..100 % but shown as signed steps from the centre:
        // shown = (stored - origin) * direction
        property int origin: 0
        property int direction: 1
        readonly property bool signed: origin !== 0
        function shown(v) { return (v - origin) * direction }
        property string caption: ""
        property string unit: ""
        spacing: Kirigami.Units.smallSpacing
        QQC2.Label { visible: num.caption !== ""; text: num.caption; opacity: 0.85 }
        QQC2.SpinBox {
            id: spin
            editable: true
            wheelEnabled: true
            stepSize: 5
            textFromValue: (v, locale) => (num.signed && v > 0 ? "+" : "") + v
            valueFromText: (text, locale) => {
                const v = parseInt(text.replace("\u2212", "-"), 10)
                return isNaN(v) ? spin.value : v
            }
            Layout.preferredWidth: Kirigami.Units.gridUnit * 6
            value: Math.max(spin.from, Math.min(spin.to, num.shown(page[num.key])))
            onValueModified: page[num.key] = num.origin + value * num.direction
        }
        QQC2.Label { visible: num.unit !== ""; text: num.unit; opacity: 0.7 }
    }

    component Pick: QQC2.ComboBox {
        property string key
        textRole: "text"; valueRole: "value"
        Component.onCompleted: currentIndex = indexOfValue(page[key])
        onActivated: page[key] = currentValue
    }
    component Swatch: KQ.ColorButton {
        property string key
        visible: page.cfg_colorMode === "custom"
        color: page[key]
        onAccepted: c => page[key] = c.toString()
    }

    component Check: QQC2.CheckBox {
        property string key
        visible: page.pill
        checked: page[key]
        onToggled: page[key] = checked
    }
    FileDialog {
        id: shapeFile
        nameFilters: [i18n("Images (*.png *.svg *.svgz *.jpg *.jpeg *.webp *.gif *.bmp)"), i18n("All files (*)")]
        onAccepted: page.cfg_pillImage = selectedFile.toString()
    }

    Kirigami.FormLayout {
        QQC2.ComboBox {
            id: styleBox
            Kirigami.FormData.label: i18n("Widget style:")
            model: [i18n("Shape"), i18n("Square"), i18n("Bar")]
        }
        QQC2.TextField {
            id: locationField
            Kirigami.FormData.label: i18n("Location:")
            placeholderText: i18n("Your city")
        }
        QQC2.CheckBox {
            visible: !page.pill
            text: i18n("Show location")
            checked: page.cfg_showLocation
            onToggled: page.cfg_showLocation = checked
        }
        QQC2.CheckBox {
            visible: !page.pill
            text: i18n("Flip: icons on the right")
            checked: page.cfg_flipLayout
            onToggled: page.cfg_flipLayout = checked
        }
        QQC2.CheckBox {
            visible: page.bar
            text: i18n("Show weather in words")
            checked: page.cfg_barShowCondition
            onToggled: page.cfg_barShowCondition = checked
        }
        QQC2.ComboBox {
            id: unitBox
            Kirigami.FormData.label: i18n("Units:")
            model: [i18n("Metric (°C, km/h, km, mm)"), i18n("Imperial (°F, mph, mi, in)")]
        }
        FontBox { Kirigami.FormData.label: i18n("Text font:"); key: "cfg_textFont" }
        FontBox { Kirigami.FormData.label: i18n("Number font:"); key: "cfg_numberFont" }

        Kirigami.Separator { Kirigami.FormData.isSection: true; Kirigami.FormData.label: i18n("Animation") }
        RowLayout {
            Kirigami.FormData.label: i18n("Bounciness:")
            QQC2.Slider {
                from: 0; to: 100; stepSize: 5; snapMode: QQC2.Slider.SnapAlways
                value: page.cfg_bounciness
                onMoved: page.cfg_bounciness = value
            }
            QQC2.Label { text: page.cfg_bounciness + "%" }
        }
        Kirigami.Separator { Kirigami.FormData.isSection: true; Kirigami.FormData.label: i18n("Colors") }
        Pick {
            Kirigami.FormData.label: i18n("Source:"); key: "cfg_colorMode"
            model: [{ text: i18n("Wallpaper"), value: "wallpaper" }, { text: i18n("System"), value: "system" },
                    { text: "kde-material-you", value: "kde-material-you" }, { text: i18n("Custom"), value: "custom" }]
        }
        Pick {
            Kirigami.FormData.label: i18n("Wallpaper shade:"); key: "cfg_shade"
            visible: page.cfg_colorMode === "wallpaper"
            model: [{ text: i18n("Auto"), value: "auto" }, { text: i18n("Light"), value: "light" }, { text: i18n("Dark"), value: "dark" }]
        }
        Swatch { Kirigami.FormData.label: i18n("Background:"); key: "cfg_customFace" }
        Swatch { Kirigami.FormData.label: i18n("Accent:"); key: "cfg_customAccent" }
        Swatch { Kirigami.FormData.label: i18n("Text:"); key: "cfg_customText" }

        // ---- shape widget only ----
        Kirigami.Separator { visible: page.pill; Kirigami.FormData.isSection: true; Kirigami.FormData.label: i18n("Shape & background") }
        QQC2.ComboBox {
            id: shapePick
            visible: page.pill
            Kirigami.FormData.label: i18n("Shape:")
            textRole: "text"; valueRole: "value"
            model: [{ text: i18n("Capsule"), value: "capsule" }, { text: i18n("8-leaf clover"), value: "clover8" },
                    { text: i18n("Bun"), value: "bun" }, { text: i18n("Cookie"), value: "cookie" },
                    { text: i18n("Gem"), value: "gem" }, { text: i18n("Pentagon"), value: "pentagon" },
                    { text: i18n("Your image"), value: "image" }]
            Component.onCompleted: currentIndex = indexOfValue(page.cfg_pillShape)
            onActivated: {
                const prev = page.cfg_pillShape
                page.cfg_pillShape = currentValue
                if (currentValue !== prev)
                    page.cfg_pillAngle = currentValue === "capsule" ? -45 : 0
            }
        }
        RowLayout {
            visible: page.pill && page.cfg_pillShape === "image"
            Kirigami.FormData.label: i18n("Image:")
            QQC2.Button { text: i18n("Choose…"); onClicked: shapeFile.open() }
            QQC2.Label {
                text: {
                    if (!page.cfg_pillImage) return i18n("none yet")
                    const base = page.cfg_pillImage.split("/").pop()
                    try { return decodeURIComponent(base) } catch (e) { return base }
                }
                elide: Text.ElideMiddle; Layout.maximumWidth: 220
            }
        }
        Num { visible: page.pill; Kirigami.FormData.label: i18n("Tilt:"); key: "cfg_pillAngle"; from: -180; to: 180; unit: "°" }
        Check { Kirigami.FormData.label: i18n("Visible items:"); key: "cfg_pillShowNumber"; text: i18n("Temperature") }
        Check { key: "cfg_pillShowIcon"; text: i18n("Weather icon") }
        Check { key: "cfg_pillShowCondition"; text: i18n("Weather in words") }
        Check { key: "cfg_pillShowDate"; text: i18n("Date") }
        Check { key: "cfg_pillShowHighLow"; text: i18n("Daily high and low") }
        QQC2.Label {
            visible: page.pill
            text: i18n("have fun mate")
            font: Kirigami.Theme.smallFont
            opacity: 0.7
        }

        // ---- Temperature ----
        Kirigami.Separator { visible: page.pill && page.cfg_pillShowNumber; Kirigami.FormData.isSection: true; Kirigami.FormData.label: i18n("Temperature") }
        Flow {
            visible: page.pill && page.cfg_pillShowNumber
            Kirigami.FormData.label: i18n("Position:")
            Layout.fillWidth: true
            spacing: Kirigami.Units.largeSpacing
            Num { caption: i18n("− Left / + Right:"); key: "cfg_pillNumberX"; origin: 50; from: -100; to: 100 }
            Num { caption: i18n("− Down / + Up:"); key: "cfg_pillNumberY"; origin: 50; direction: -1; from: -100; to: 100 }
        }
        Num { visible: page.pill && page.cfg_pillShowNumber; Kirigami.FormData.label: i18n("Size:"); key: "cfg_pillNumberSize"; from: 1; to: 1000000; unit: "%" }

        // ---- Weather icon ----
        Kirigami.Separator { visible: page.pill && page.cfg_pillShowIcon; Kirigami.FormData.isSection: true; Kirigami.FormData.label: i18n("Weather icon") }
        Flow {
            visible: page.pill && page.cfg_pillShowIcon
            Kirigami.FormData.label: i18n("Position:")
            Layout.fillWidth: true
            spacing: Kirigami.Units.largeSpacing
            Num { caption: i18n("− Left / + Right:"); key: "cfg_pillIconX"; origin: 50; from: -100; to: 100 }
            Num { caption: i18n("− Down / + Up:"); key: "cfg_pillIconY"; origin: 50; direction: -1; from: -100; to: 100 }
        }
        Num { visible: page.pill && page.cfg_pillShowIcon; Kirigami.FormData.label: i18n("Size:"); key: "cfg_pillIconSize"; from: 0; to: 1000000; unit: "%" }

        // ---- Weather in words ----
        Kirigami.Separator { visible: page.pill && page.cfg_pillShowCondition; Kirigami.FormData.isSection: true; Kirigami.FormData.label: i18n("Weather in words") }
        Flow {
            visible: page.pill && page.cfg_pillShowCondition
            Kirigami.FormData.label: i18n("Position:")
            Layout.fillWidth: true
            spacing: Kirigami.Units.largeSpacing
            Num { caption: i18n("− Left / + Right:"); key: "cfg_pillConditionX"; origin: 50; from: -100; to: 100 }
            Num { caption: i18n("− Down / + Up:"); key: "cfg_pillConditionY"; origin: 50; direction: -1; from: -100; to: 100 }
        }
        Flow {
            visible: page.pill && page.cfg_pillShowCondition
            Kirigami.FormData.label: i18n("Style:")
            Layout.fillWidth: true
            spacing: Kirigami.Units.largeSpacing
            Num { caption: i18n("Size:"); key: "cfg_pillConditionSize"; from: 1; to: 1000; unit: "%" }
            Num { caption: i18n("Tilt:"); key: "cfg_pillConditionTilt"; from: -180; to: 180; unit: "°" }
        }

        // ---- Date ----
        Kirigami.Separator { visible: page.pill && page.cfg_pillShowDate; Kirigami.FormData.isSection: true; Kirigami.FormData.label: i18n("Date") }
        QQC2.TextField {
            visible: page.pill && page.cfg_pillShowDate
            Kirigami.FormData.label: i18n("Format:")
            text: page.cfg_pillDateFormat
            onTextEdited: page.cfg_pillDateFormat = text
        }
        QQC2.Label {
            visible: page.pill && page.cfg_pillShowDate
            text: i18n("d day · ddd Mon · dddd Monday · MMM Dec · yyyy year · hh:mm time")
            font: Kirigami.Theme.smallFont
            opacity: 0.7
        }
        Flow {
            visible: page.pill && page.cfg_pillShowDate
            Kirigami.FormData.label: i18n("Position:")
            Layout.fillWidth: true
            spacing: Kirigami.Units.largeSpacing
            Num { caption: i18n("− Left / + Right:"); key: "cfg_pillDateX"; origin: 50; from: -100; to: 100 }
            Num { caption: i18n("− Down / + Up:"); key: "cfg_pillDateY"; origin: 50; direction: -1; from: -100; to: 100 }
        }
        Flow {
            visible: page.pill && page.cfg_pillShowDate
            Kirigami.FormData.label: i18n("Style:")
            Layout.fillWidth: true
            spacing: Kirigami.Units.largeSpacing
            Num { caption: i18n("Size:"); key: "cfg_pillDateSize"; from: 1; to: 1000; unit: "%" }
            Num { caption: i18n("Tilt:"); key: "cfg_pillDateTilt"; from: -180; to: 180; unit: "°" }
        }

        // ---- Daily high and low ----
        Kirigami.Separator { visible: page.pill && page.cfg_pillShowHighLow; Kirigami.FormData.isSection: true; Kirigami.FormData.label: i18n("Daily high and low") }
        Pick {
            visible: page.pill && page.cfg_pillShowHighLow
            Kirigami.FormData.label: i18n("Arrangement:"); key: "cfg_pillHighLowLayout"
            model: [{ text: i18n("Side by side"), value: 0 }, { text: i18n("High over low"), value: 1 }, { text: i18n("Low over high"), value: 2 }]
        }
        Flow {
            visible: page.pill && page.cfg_pillShowHighLow
            Kirigami.FormData.label: i18n("Position:")
            Layout.fillWidth: true
            spacing: Kirigami.Units.largeSpacing
            Num { caption: i18n("− Left / + Right:"); key: "cfg_pillHighLowX"; origin: 50; from: -100; to: 100 }
            Num { caption: i18n("− Down / + Up:"); key: "cfg_pillHighLowY"; origin: 50; direction: -1; from: -100; to: 100 }
        }
        Flow {
            visible: page.pill && page.cfg_pillShowHighLow
            Kirigami.FormData.label: i18n("Style:")
            Layout.fillWidth: true
            spacing: Kirigami.Units.largeSpacing
            Num { caption: i18n("Size:"); key: "cfg_pillHighLowSize"; from: 1; to: 1000; unit: "%" }
            Num { caption: i18n("Separation:"); key: "cfg_pillHighLowGap"; from: -20; to: 100; unit: "%" }
        }

        QQC2.Button {
            visible: page.pill
            text: i18n("Reset layout")
            icon.name: "edit-undo"
            onClicked: {
                page.cfg_pillNumberSize = 86; page.cfg_pillNumberX = 60; page.cfg_pillNumberY = 48
                page.cfg_pillIconSize = 120; page.cfg_pillIconX = 36; page.cfg_pillIconY = 67
                page.cfg_pillHighLowX = 50; page.cfg_pillHighLowY = 84
                page.cfg_pillHighLowSize = 9; page.cfg_pillHighLowGap = 3
                page.cfg_pillAngle = page.cfg_pillShape === "capsule" ? -45 : 0
            }
        }

        // ---- square only ----
        Kirigami.Separator { visible: page.square; Kirigami.FormData.isSection: true; Kirigami.FormData.label: i18n("More details") }
        QQC2.ComboBox {
            id: lowerBox
            visible: page.square
            Kirigami.FormData.label: i18n("Bottom section:")
            model: [i18n("Daily high and low"), i18n("Detail cards"), i18n("Nothing")]
        }
        QQC2.ComboBox {
            id: pressureBox
            visible: page.square && lowerBox.currentIndex === 1
            Kirigami.FormData.label: i18n("Pressure unit:")
            model: ["hPa", "mmHg"]
        }
        QQC2.ComboBox {
            id: aqiBox
            visible: page.square && lowerBox.currentIndex === 1
            Kirigami.FormData.label: i18n("Air quality scale:")
            model: [i18n("US AQI"), i18n("European AQI")]
        }
        CardOrder {
            visible: page.square && lowerBox.currentIndex === 1
            Kirigami.FormData.label: i18n("Cards (drag to reorder):")
            Kirigami.FormData.labelAlignment: Qt.AlignTop
            names: ({ precipitation: i18n("Precipitation"), wind: i18n("Wind"), aqi: i18n("Air quality"),
                      pollen: i18n("Pollen (Europe only)"), humidity: i18n("Humidity"), uv: i18n("UV index"),
                      visibility: i18n("Visibility"), pressure: i18n("Pressure"), sun: i18n("Sun"), moon: i18n("Moon") })
            cards: page.cfg_cards
            order: page.cfg_cardOrder
            onEdited: (cards, order) => { page.cfg_cardOrder = order; page.cfg_cards = cards }
        }
    }
}
