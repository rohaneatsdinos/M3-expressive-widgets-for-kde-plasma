import QtQuick
import QtQuick.Controls as C
import QtQuick.Dialogs

Row {
    id: picker
    property string path: ""
    spacing: 8
    C.Button { text: "Choose image…"; icon.name: "document-open"; onClicked: dialog.open() }
    Image {
        visible: status === Image.Ready
        width: 32; height: 32; anchors.verticalCenter: parent.verticalCenter
        source: picker.path; sourceSize: Qt.size(64, 64); fillMode: Image.PreserveAspectFit
    }
    C.Label {
        anchors.verticalCenter: parent.verticalCenter
        width: Math.min(implicitWidth, 160); elide: Text.ElideMiddle
        text: picker.path ? decodeURIComponent(picker.path.split("/").pop()) : "No image chosen"
    }
    FileDialog {
        id: dialog
        title: "Choose a shape image"
        nameFilters: ["Images (*.png *.jpg *.jpeg *.webp *.bmp *.gif *.svg)", "All files (*)"]
        onAccepted: picker.path = selectedFile.toString()
    }
}
