import QtQuick
import QtQuick.Controls as QQC
import QtQuick.Layouts
import QtQuick.Dialogs
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM

KCM.SimpleKCM {
    id: page
    property alias cfg_dialogEnabled: dialog.checked
    property alias cfg_tabAlarm: alarm.checked
    property alias cfg_tabTimer: timer.checked
    property alias cfg_tabStopwatch: stopwatch.checked
    property string cfg_dialogSide
    property string cfg_hourFormat
    property string cfg_alarmSound
    property string cfg_soundFile
    component Sound: RowLayout {
        id: pick
        property string key
        QQC.Button { text: page[pick.key] ? decodeURIComponent(page[pick.key].split("/").pop()) : "Choose…"; onClicked: dlg.open() }
        QQC.Button { icon.name: "edit-clear"; onClicked: page[pick.key] = "" }
        FileDialog { id: dlg; nameFilters: ["Audio (*.wav *.ogg *.oga *.mp3 *.flac)"]; onAccepted: page[pick.key] = selectedFile.toString() }
    }
    // with nothing left to show, the dialog turns itself off
    function tabChanged() { if (!alarm.checked && !timer.checked && !stopwatch.checked) dialog.checked = false }

    Kirigami.FormLayout {
        QQC.CheckBox {
            id: dialog
            Kirigami.FormData.label: "Dialog:"; text: "Open a dialog when the clock is clicked"
            onToggled: if (checked && !alarm.checked && !timer.checked && !stopwatch.checked) timer.checked = true
        }
        QQC.ComboBox {
            Kirigami.FormData.label: "Appears on:"
            enabled: dialog.checked
            model: ["auto", "left", "right", "top", "bottom"]
            currentIndex: model.indexOf(page.cfg_dialogSide)
            onActivated: page.cfg_dialogSide = currentText
        }
        Kirigami.Separator { Kirigami.FormData.isSection: true; Kirigami.FormData.label: "Alarm" }
        QQC.CheckBox { id: alarm; text: "Show alarm"; enabled: dialog.checked; onToggled: page.tabChanged() }
        QQC.ComboBox {
            Kirigami.FormData.label: "Time format:"
            enabled: alarm.checked && dialog.checked
            model: ["12h", "24h"]
            currentIndex: model.indexOf(page.cfg_hourFormat)
            onActivated: page.cfg_hourFormat = currentText
        }
        Sound { Kirigami.FormData.label: "Alarm tone:"; key: "cfg_alarmSound"; enabled: alarm.checked && dialog.checked }
        Kirigami.Separator { Kirigami.FormData.isSection: true; Kirigami.FormData.label: "Timer" }
        QQC.CheckBox { id: timer; text: "Show timer"; enabled: dialog.checked; onToggled: page.tabChanged() }
        Sound { Kirigami.FormData.label: "Chime:"; key: "cfg_soundFile"; enabled: timer.checked && dialog.checked }
        Kirigami.Separator { Kirigami.FormData.isSection: true; Kirigami.FormData.label: "Stopwatch" }
        QQC.CheckBox { id: stopwatch; text: "Show stopwatch"; enabled: dialog.checked; onToggled: page.tabChanged() }
        QQC.Label { text: "Saved alarms do not ring while Alarm is turned off."; opacity: 0.7 }
    }
}
