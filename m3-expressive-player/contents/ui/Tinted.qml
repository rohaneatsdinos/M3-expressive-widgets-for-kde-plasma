import QtQuick
import QtQuick.Effects

// A picture's opaque parts painted in one colour.
Item {
    id: t
    property string mask
    property color color
    readonly property bool sized: width > 0 && height > 0
    Rectangle { id: paint; anchors.fill: parent; color: t.color; visible: false; layer.enabled: t.sized }
    Item {
        id: stencil
        anchors.fill: parent; visible: false; layer.enabled: t.sized
        Image { anchors.fill: parent; source: t.mask; fillMode: Image.PreserveAspectFit; sourceSize: Qt.size(256, 256); smooth: true }
    }
    MultiEffect {
        anchors.fill: parent; visible: !!t.mask
        autoPaddingEnabled: false
        source: paint
        maskEnabled: true; maskSource: stencil; maskThresholdMin: 0.5; maskSpreadAtMin: 1
    }
}
