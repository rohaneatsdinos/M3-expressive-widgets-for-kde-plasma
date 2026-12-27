import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import QtQuick.Dialogs
import Qt.labs.folderlistmodel
import org.kde.kcmutils as KCM
import "../weather.js" as Weather

KCM.SimpleKCM {
    id: page
    property string cfg_customIcons
    readonly property var names: ["blizzard", "blowing_snow", "clear_day", "clear_night", "cloudy", "cloudy_with_rain", "cloudy_with_snow", "cloudy_with_sunny", "drizzle", "flurries", "haze_fog_dust_smoke", "heavy_rain", "heavy_snow", "hurricane", "icy", "isolated_scattered_thunderstorms_day", "isolated_scattered_thunderstorms_night", "isolated_thunderstorms", "mixed_rain_hail_sleet", "mixed_rain_snow", "mostly_clear_day", "mostly_clear_night", "mostly_cloudy_day", "mostly_cloudy_night", "partly_cloudy_day", "partly_cloudy_night", "rain_with_cloudy", "rain_with_snow", "rain_with_sunny", "scattered_showers_day", "scattered_showers_night", "scattered_snow_showers_day", "scattered_snow_showers_night", "showers_rain", "showers_snow", "sleet_hail", "snow_with_cloudy", "snow_with_rain", "snow_with_sunny", "strong_thunderstorms", "sunny_with_cloudy", "sunny_with_rain", "sunny_with_snow", "thunderstorms", "tropical_storm_hurricane", "umbrella", "very_cold", "very_hot", "windy"]
    readonly property var chosen: {
        try { return JSON.parse(cfg_customIcons || "{}") } catch (e) { return {} }
    }
    property string picking: ""

    function set(name, url) {
        const all = Object.assign({}, chosen)
        if (url) all[name] = url; else delete all[name]
        cfg_customIcons = JSON.stringify(all)
    }
    function title(name) {
        const t = name.replace(/_/g, " ")
        return t.charAt(0).toUpperCase() + t.slice(1)
    }

    FileDialog {
        id: file
        title: i18n("Choose an image")
        nameFilters: [i18n("Images (*.png *.svg *.svgz *.jpg *.jpeg *.webp *.gif *.bmp)"), i18n("All files (*)")]
        onAccepted: page.set(page.picking, selectedFile.toString())
    }
    FolderDialog {
        id: folder
        title: i18n("Choose an icon pack folder")
        onAccepted: { pack.folder = selectedFolder; pack.wanted = true; pack.apply() }
    }
    // fills every slot whose name matches a file in the folder
    FolderListModel {
        id: pack
        property bool wanted: false
        showDirs: false
        nameFilters: ["*.png", "*.svg", "*.svgz", "*.jpg", "*.jpeg", "*.webp", "*.gif", "*.bmp"]
        caseSensitive: false
        onStatusChanged: apply()
        function apply() {
            if (!wanted || status !== FolderListModel.Ready) return
            const all = Object.assign({}, page.chosen)
            for (let i = 0; i < count; i++) {
                const name = Weather.slot(get(i, "fileBaseName"))
                if (page.names.indexOf(name) >= 0) all[name] = get(i, "fileUrl").toString()
            }
            page.cfg_customIcons = JSON.stringify(all)
            wanted = false
        }
    }

    ColumnLayout {
        RowLayout {
            QQC2.Button { text: i18n("Load a pack folder…"); icon.name: "folder-open"; onClicked: folder.open() }
            QQC2.Button { text: i18n("Reset all"); icon.name: "edit-undo"; onClicked: page.cfg_customIcons = "{}" }
        }
        QQC2.Label {
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            opacity: 0.7
            text: i18n("In a pack, name each file after its weather, for example partly_cloudy_day.png. You can also choose images one by one.")
        }
        Repeater {
            model: page.names
            RowLayout {
                id: row
                required property string modelData
                Layout.fillWidth: true
                Image {
                    Layout.preferredWidth: 32; Layout.preferredHeight: 32
                    sourceSize: Qt.size(64, 64)
                    fillMode: Image.PreserveAspectFit
                    source: page.chosen[row.modelData]
                            || Qt.resolvedUrl("../../icons/" + Weather.iconFile(row.modelData))
                }
                QQC2.Label { Layout.fillWidth: true; text: page.title(row.modelData) }
                QQC2.Button { text: i18n("Choose…"); onClicked: { page.picking = row.modelData; file.open() } }
                QQC2.Button {
                    icon.name: "edit-undo"
                    enabled: !!page.chosen[row.modelData]
                    onClicked: page.set(row.modelData, "")
                }
            }
        }
    }
}
