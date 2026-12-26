import QtQuick
import QtQuick.Controls as QQC
import QtQuick.Layouts
import QtQuick.Dialogs
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM
import org.kde.kquickcontrols as KQ

KCM.SimpleKCM {
    id: page
    property string cfg_face
    property string cfg_tone
    property string cfg_hourStyle
    property string cfg_minuteStyle
    property string cfg_secondStyle
    property string cfg_fontFamily
    property string cfg_faceImage
    property string cfg_soundFile
    property string cfg_dateMode
    property string cfg_datePos
    property string cfg_dateFormat
    property string cfg_colorMode
    property string cfg_customFace
    property string cfg_customAccent
    property string cfg_customText

    property string cfg_shape
    property int cfg_dateSize
    property int cfg_dateX
    property int cfg_dateY
    property string cfg_faceFont
    property string cfg_hourFormat
    property string cfg_alarmSound
    property string cfg_dateFont
    property var images: ["Images (*.png *.jpg *.jpeg *.svg *.webp)"]
    property string cfg_motion
    property string cfg_shade
    property int cfg_bounciness
    property string cfg_hourImage
    property string cfg_minuteImage
    property string cfg_secondImage
    property int cfg_hourSize
    property int cfg_hourWidth
    property int cfg_minuteSize
    property int cfg_minuteWidth
    property int cfg_secondSize
    property int cfg_secondWidth
    component Percent: QQC.SpinBox {
        property string key
        // no practical cap; type any number or use the arrows
        from: 1; to: 1000000; stepSize: 10
        editable: true
        value: page[key]
        onValueModified: page[key] = value
    }
    component Offset: QQC.SpinBox {
        property string key
        from: -200; to: 200; stepSize: 5
        editable: true
        value: page[key]
        onValueModified: page[key] = value
    }
    component Choice: QQC.ComboBox {
        property string key
        currentIndex: model.indexOf(page[key])
        onActivated: page[key] = currentText
    }
    component Swatch: KQ.ColorButton {
        property string key
        visible: page.cfg_colorMode === "custom"
        color: page[key]
        onAccepted: c => page[key] = c.toString()
    }
    component FilePick: RowLayout {
        id: pick
        property string key
        property var filters
        QQC.Button { text: page[pick.key] ? decodeURIComponent(page[pick.key].split("/").pop()) : "Choose…"; onClicked: dlg.open() }
        QQC.Button { icon.name: "edit-clear"; onClicked: page[pick.key] = "" }
        FileDialog { id: dlg; nameFilters: pick.filters; onAccepted: page[pick.key] = selectedFile.toString() }
    }
    Kirigami.FormLayout {
        Kirigami.Separator { Kirigami.FormData.isSection: true; Kirigami.FormData.label: "Clock face" }
        QQC.ComboBox {
            Kirigami.FormData.label: "Shape:"
            textRole: "text"; valueRole: "value"
            model: [
                { text: "12-sided cookie", value: "cookie" }, { text: "9-sided cookie", value: "cookie9" },
                { text: "Soft burst", value: "burst" }, { text: "4-sided cookie", value: "clover" },
                { text: "Gem", value: "gem" }, { text: "Square", value: "square" },
                { text: "Circle", value: "circle" }, { text: "Your image", value: "image" }
            ]
            Component.onCompleted: currentIndex = indexOfValue(page.cfg_shape)
            onActivated: page.cfg_shape = currentValue
        }
        Choice { Kirigami.FormData.label: "Face design:"; key: "cfg_face"; model: ["none", "numeral", "sticks", "image"] }
        Choice { Kirigami.FormData.label: "Face fill:"; key: "cfg_tone"; model: ["container","surface","filled"] }
        FilePick { Kirigami.FormData.label: "Face image:"; key: "cfg_faceImage"; visible: page.cfg_face === "image" || page.cfg_shape === "image"; filters: page.images }
        Choice { Kirigami.FormData.label: "Clock face font:"; key: "cfg_faceFont"; model: Qt.fontFamilies() }
        Choice { Kirigami.FormData.label: "Dialog font:"; key: "cfg_fontFamily"; model: Qt.fontFamilies() }
        Choice { Kirigami.FormData.label: "Second hand movement:"; key: "cfg_motion"; model: ["smooth","step"] }
        RowLayout {
            Kirigami.FormData.label: "Bounciness:"
            QQC.Slider {
                from: 0; to: 100; stepSize: 5; snapMode: QQC.Slider.SnapAlways
                value: page.cfg_bounciness
                onMoved: page.cfg_bounciness = value
            }
            QQC.Label { text: page.cfg_bounciness + "%" }
        }
        Kirigami.Separator { Kirigami.FormData.isSection: true; Kirigami.FormData.label: "Hour hand" }
        Choice { Kirigami.FormData.label: "Style:"; key: "cfg_hourStyle"; model: ["auto","pill","outline","line","image","none"] }
        FilePick { Kirigami.FormData.label: "Image (pointing up):"; key: "cfg_hourImage"; visible: page.cfg_hourStyle === "image"; filters: page.images }
        Percent { Kirigami.FormData.label: "Length %:"; key: "cfg_hourSize" }
        Percent { Kirigami.FormData.label: "Thickness %:"; key: "cfg_hourWidth" }
        Kirigami.Separator { Kirigami.FormData.isSection: true; Kirigami.FormData.label: "Minute hand" }
        Choice { Kirigami.FormData.label: "Style:"; key: "cfg_minuteStyle"; model: ["auto","pill","outline","line","image","none"] }
        FilePick { Kirigami.FormData.label: "Image (pointing up):"; key: "cfg_minuteImage"; visible: page.cfg_minuteStyle === "image"; filters: page.images }
        Percent { Kirigami.FormData.label: "Length %:"; key: "cfg_minuteSize" }
        Percent { Kirigami.FormData.label: "Thickness %:"; key: "cfg_minuteWidth" }
        Kirigami.Separator { Kirigami.FormData.isSection: true; Kirigami.FormData.label: "Second hand" }
        Choice { Kirigami.FormData.label: "Style:"; key: "cfg_secondStyle"; model: ["auto","dot","line","image","none"] }
        FilePick { Kirigami.FormData.label: "Image (pointing up):"; key: "cfg_secondImage"; visible: page.cfg_secondStyle === "image"; filters: page.images }
        Percent { Kirigami.FormData.label: "Length %:"; key: "cfg_secondSize" }
        Percent { Kirigami.FormData.label: "Thickness %:"; key: "cfg_secondWidth" }
        Kirigami.Separator { Kirigami.FormData.isSection: true; Kirigami.FormData.label: "Colours" }
        Choice { Kirigami.FormData.label: "Source:"; key: "cfg_colorMode"; model: ["system","wallpaper","kde-material-you","custom"] }
        Choice { Kirigami.FormData.label: "Wallpaper shade:"; key: "cfg_shade"; visible: page.cfg_colorMode === "wallpaper"; model: ["light","dark","auto"] }
        Swatch { Kirigami.FormData.label: "Face:"; key: "cfg_customFace" }
        Swatch { Kirigami.FormData.label: "Accent:"; key: "cfg_customAccent" }
        Swatch { Kirigami.FormData.label: "Text:"; key: "cfg_customText" }
        Kirigami.Separator { Kirigami.FormData.isSection: true; Kirigami.FormData.label: "Date" }
        Choice { Kirigami.FormData.label: "Date:"; key: "cfg_dateMode"; model: ["orbit", "fixed", "off"] }
        Choice { Kirigami.FormData.label: "Fixed position:"; key: "cfg_datePos"; visible: page.cfg_dateMode === "fixed"; model: ["top", "bottom", "left", "right", "center"] }
        Choice { Kirigami.FormData.label: "Date font:"; key: "cfg_dateFont"; model: Qt.fontFamilies(); visible: page.cfg_dateMode !== "off" }
        Percent { Kirigami.FormData.label: "Date size %:"; key: "cfg_dateSize"; visible: page.cfg_dateMode !== "off" }
        Offset { Kirigami.FormData.label: "Date X % (− left, + right):"; key: "cfg_dateX"; visible: page.cfg_dateMode !== "off" }
        Offset { Kirigami.FormData.label: "Date Y % (− up, + down):"; key: "cfg_dateY"; visible: page.cfg_dateMode !== "off" }
        QQC.ComboBox {
            Kirigami.FormData.label: "Date format:"
            editable: true
            model: ["ddd, d MMM", "dddd d", "dddd\\nd MMMM", "ddd d", "dd/MM/yyyy", "d MMM yyyy", "yyyy-MM-dd"]
            Component.onCompleted: editText = page.cfg_dateFormat
            onEditTextChanged: if (activeFocus || pressed) page.cfg_dateFormat = editText
            onActivated: page.cfg_dateFormat = currentText
        }
        Kirigami.Separator { Kirigami.FormData.isSection: true; Kirigami.FormData.label: "Timer" }
        FilePick { Kirigami.FormData.label: "Chime:"; key: "cfg_soundFile"; filters: ["Audio (*.wav *.ogg *.oga *.mp3 *.flac)"] }
        Kirigami.Separator { Kirigami.FormData.isSection: true; Kirigami.FormData.label: "Alarm" }
        Choice { Kirigami.FormData.label: "Time format:"; key: "cfg_hourFormat"; model: ["12h", "24h"] }
        FilePick { Kirigami.FormData.label: "Alarm tone:"; key: "cfg_alarmSound"; filters: ["Audio (*.wav *.ogg *.oga *.mp3 *.flac)"] }
    }
}

