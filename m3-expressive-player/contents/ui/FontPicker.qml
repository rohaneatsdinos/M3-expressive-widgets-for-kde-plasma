import QtQuick
import QtQuick.Controls as C
import QtQuick.Layouts
import org.kde.kirigami as K

C.Button {
    id: picker
    property string family: "" // empty means the bundled font
    FontLoader { id: bundled; source: Qt.resolvedUrl("../fonts/GoogleSansFlex.ttf") }
    readonly property string bundledName: bundled.status === FontLoader.Ready ? bundled.name : "Google Sans Flex"

    text: family || bundledName + " (bundled)"
    icon.name: "preferences-desktop-font"
    onClicked: { search.text = ""; fill(); dialog.open() }

    function fill() {
        const q = search.text.trim().toLowerCase()
        const match = name => name.toLowerCase().indexOf(q) >= 0
        fonts.clear()
        if (match(bundledName)) fonts.append({ group: "Bundled", name: bundledName, value: "" })
        for (const name of Qt.fontFamilies())
            if (name !== bundledName && match(name)) fonts.append({ group: "Installed", name: name, value: name })
    }

    ListModel { id: fonts }

    C.Dialog {
        id: dialog
        parent: C.Overlay.overlay
        anchors.centerIn: parent
        width: Math.min(parent ? parent.width - 40 : 400, K.Units.gridUnit * 22)
        height: Math.min(parent ? parent.height - 40 : 400, K.Units.gridUnit * 26)
        modal: true
        title: "Choose a font"
        standardButtons: C.Dialog.Cancel
        onOpened: search.forceActiveFocus()
        contentItem: ColumnLayout {
            C.TextField { id: search; Layout.fillWidth: true; placeholderText: "Search fonts…"; onTextEdited: picker.fill() }
            ListView {
                Layout.fillWidth: true; Layout.fillHeight: true
                clip: true
                model: fonts
                section.property: "group"
                section.delegate: C.Label { required property string section; text: section; font.bold: true; padding: 6 }
                C.ScrollBar.vertical: C.ScrollBar {}
                delegate: C.ItemDelegate {
                    id: row
                    required property string name
                    required property string value
                    width: ListView.view.width
                    text: name
                    font.family: name
                    highlighted: value === picker.family
                    onClicked: { picker.family = row.value; dialog.close() }
                }
            }
        }
    }
}
