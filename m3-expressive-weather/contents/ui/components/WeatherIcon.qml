import QtQuick
import "../weather.js" as Weather

Image {
    property var sample: null
    property bool dark: true
    property var custom: ({})
    readonly property string name: sample ? Weather.iconName(sample, dark) : ""
    readonly property string own: name ? (custom[Weather.slot(name)] || "") : ""

    source: !name ? "" : own ? own : Qt.resolvedUrl("../../icons/" + Weather.iconFile(name))
    // fixed size: following the width would reload the file on every frame of a resize
    sourceSize: Qt.size(128, 128)
    z: 100
    fillMode: Image.PreserveAspectFit
    smooth: true
    mipmap: false
}
