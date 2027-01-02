import QtQuick
import QtQuick.Controls as C

C.ComboBox {
    id: box
    property var options: [] // [{ value, text }]
    property string value
    property string fallback
    signal picked(string value)
    model: options
    textRole: "text"
    function sync() {
        const find = v => options.findIndex(o => o.value === v)
        currentIndex = Math.max(0, find(value) >= 0 ? find(value) : find(fallback))
    }
    onValueChanged: sync()
    onOptionsChanged: Qt.callLater(sync)
    Component.onCompleted: sync()
    onActivated: index => box.picked(options[index].value)
}
