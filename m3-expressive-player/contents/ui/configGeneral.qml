import QtQuick
import QtQuick.Controls as C
import org.kde.kirigami as K
import org.kde.kcmutils as KCM
import org.kde.kquickcontrols as KQ
KCM.SimpleKCM {
 id: page
 property alias cfg_showCover: showCover.checked
 property alias cfg_showText: showText.checked
 property alias cfg_showSource: showSource.checked
 property alias cfg_showProgress: showProgress.checked
 property int cfg_progressStyle
 property string cfg_handleShape
 property alias cfg_handleImage: handlePick.path
 property alias cfg_handleAngle: handleAngle.value
 property alias cfg_playImage: playPick.path
 property alias cfg_enableLyrics: enableLyrics.checked
 property alias cfg_showPrev: showPrev.checked
 property alias cfg_showPlay: showPlay.checked
 property alias cfg_showNext: showNext.checked
 property alias cfg_reverseSkip: reverseSkip.checked
 property alias cfg_spin: spin.checked
 property alias cfg_style: styleBox.currentIndex
 property alias cfg_colorSource: source.currentIndex
 property alias cfg_boxCorner: boxCorner.value
 property alias cfg_bgOpacity: bgOpacity.value
 property int cfg_bounciness
 onCfg_bouncinessChanged: if (Math.round(bounce.value) !== cfg_bounciness) bounce.value = cfg_bounciness
 property alias cfg_lyricsOffset: offset.value
 property alias cfg_customBg: customBg.color
 property alias cfg_customAccent: customAccent.color
 property alias cfg_fontFamily: fontPick.family
 property alias cfg_roundedFont: roundedFont.checked
 property string cfg_artShape
 property string cfg_playShape
 // lyricsOn and lastPlayer are left out: the widget changes them, and Apply would undo that
 readonly property bool shapeStyle: styleBox.currentIndex === 0
 readonly property bool hasCover: shapeStyle || showCover.checked
 readonly property bool hasBar: !shapeStyle && showProgress.checked
 K.FormLayout {
  K.Separator { K.FormData.isSection: true; K.FormData.label: "Style" }
  C.ComboBox { id: styleBox; K.FormData.label: "Widget style"; model: ["Shape", "Pill", "Box"] }
  ShapeCombo {
   K.FormData.label: "Cover shape"
   visible: page.hasCover
   options: [{ value: "none", text: "None" }, { value: "cookie-7-sided", text: "7-sided cookie" }, { value: "cookie-4-sided", text: "4-sided cookie" }, { value: "circle", text: "Circle" }]
   value: page.cfg_artShape; fallback: "cookie-7-sided"
   onPicked: v => page.cfg_artShape = v
  }
  ShapeCombo {
   K.FormData.label: "Play button shape"
   visible: page.shapeStyle && showPlay.checked
   options: [{ value: "none", text: "None" }, { value: "cookie-12-sided", text: "12-sided cookie" }, { value: "cookie-4-sided", text: "4-sided cookie" }, { value: "circle", text: "Circle" }, { value: "custom", text: "Custom image" }]
   value: page.cfg_playShape; fallback: "cookie-12-sided"
   onPicked: v => page.cfg_playShape = v
  }
  ImagePicker { id: playPick; K.FormData.label: "Play button image"; visible: page.shapeStyle && showPlay.checked && page.cfg_playShape === "custom" }
  C.Label { visible: playPick.visible; text: "Use a picture with a transparent background"; font: K.Theme.smallFont; opacity: 0.7 }
  C.SpinBox { id: boxCorner; K.FormData.label: "Corner radius %"; visible: styleBox.currentIndex === 2; from: 0; to: 200; stepSize: 10 }
  K.Separator { K.FormData.isSection: true; K.FormData.label: "Colors" }
  C.ComboBox { id: source; K.FormData.label: "Color source"; model: ["System", "Wallpaper", "Song cover", "Custom"] }
  KQ.ColorButton { id: customBg; K.FormData.label: "Background"; visible: source.currentIndex === 3 }
  KQ.ColorButton { id: customAccent; K.FormData.label: "Accent"; visible: source.currentIndex === 3 }
  C.SpinBox { id: bgOpacity; K.FormData.label: "Background opacity %"; visible: !page.shapeStyle; from: 0; to: 100 }
  K.Separator { K.FormData.isSection: true; K.FormData.label: "Content" }
  C.CheckBox { id: showCover; text: "Cover image"; visible: !page.shapeStyle }
  C.CheckBox { id: showText; text: "Title and artist"; visible: !page.shapeStyle }
  C.CheckBox { id: showSource; text: "Current media button" }
  C.CheckBox { id: showProgress; text: "Progress bar"; visible: !page.shapeStyle }
  ShapeCombo { // the Shape style has no bar, only the ring
   K.FormData.label: "Progress"
   visible: page.shapeStyle
   options: [{ value: "none", text: "None" }, { value: "around", text: "Around the cover" }]
   value: showProgress.checked ? "around" : "none"; fallback: "around"
   onPicked: v => showProgress.checked = v === "around"
  }
  ShapeCombo {
   K.FormData.label: "Progress style"
   visible: page.hasBar
   readonly property var bars: [{ value: "-1", text: "Wavy" }, { value: "1", text: "Straight" }, { value: "2", text: "Thick" }, { value: "3", text: "Dotted" }, { value: "4", text: "Zigzag" }]
   options: showCover.checked ? bars.concat([{ value: "5", text: "Around the cover (view only)" }]) : bars
   value: String(page.cfg_progressStyle); fallback: "-1"
   onPicked: v => page.cfg_progressStyle = Number(v)
  }
  ShapeCombo {
   K.FormData.label: "Progress handle"
   visible: page.hasBar
   options: [{ value: "none", text: "None" }, { value: "dot", text: "Dot" }, { value: "bar", text: "Bar" }, { value: "arrow", text: "Arrow" }, { value: "custom", text: "Custom image" }]
   value: page.cfg_handleShape; fallback: "bar"
   onPicked: v => page.cfg_handleShape = v
  }
  ImagePicker { id: handlePick; K.FormData.label: "Handle image"; visible: page.hasBar && page.cfg_handleShape === "custom" }
  C.SpinBox { id: handleAngle; K.FormData.label: "Handle rotation (degrees)"; visible: page.hasBar && page.cfg_handleShape === "custom"; from: 0; to: 359; stepSize: 15; editable: true; wrap: true }
  C.CheckBox { id: enableLyrics; text: "Lyrics" }
  C.SpinBox { id: offset; K.FormData.label: "Lyrics offset (ms)"; visible: enableLyrics.checked; from: -10000; to: 10000; stepSize: 100 }
  K.Separator { K.FormData.isSection: true; K.FormData.label: "Buttons" }
  C.CheckBox { id: showPrev; text: "Previous" }
  C.CheckBox { id: showPlay; text: "Play/pause" }
  C.CheckBox { id: showNext; text: "Next" }
  C.CheckBox { id: reverseSkip; text: "Put next on the left"; visible: showPrev.checked || showNext.checked }
  K.Separator { K.FormData.isSection: true; K.FormData.label: "Motion and text" }
  C.Slider {
   id: bounce
   K.FormData.label: "Bounciness"
   from: 0; to: 100; stepSize: 5; snapMode: C.Slider.SnapAlways
   value: page.cfg_bounciness
   onMoved: page.cfg_bounciness = Math.round(value)
  }
  C.CheckBox { id: spin; text: "Rotate the cover shape while playing"; visible: page.hasCover && page.cfg_artShape !== "none" }
  FontPicker { id: fontPick; K.FormData.label: "Font" }
  C.CheckBox { id: roundedFont; text: "Rounded letters (Google Sans Flex)"; visible: fontPick.family === "" || fontPick.family === "Google Sans Flex" }
 }
}
