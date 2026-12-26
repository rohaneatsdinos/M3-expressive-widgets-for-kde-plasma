import QtQuick
import "."

// Sideways entrance, 0 (away) to 1 (in place). It slides a little past and settles;
// leaving is the same curve run backwards.
QtObject {
    id: s
    property bool shown: false
    property real value: 0
    function go() {
        move.stop()
        move.easing.type = shown ? Easing.OutBack : Easing.InBack
        move.to = shown ? 1 : 0
        if (M3Motion.animationsEnabled) move.start()
        else value = move.to
    }
    onShownChanged: go()
    Component.onCompleted: value = shown ? 1 : 0
    property NumberAnimation _move: NumberAnimation {
        id: move
        target: s; property: "value"
        duration: s.shown ? 320 : 220; easing.overshoot: 1.4
    }
}
