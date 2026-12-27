import QtQuick
import "."

NumberAnimation {
    property var token: M3Motion.fastSpatial
    duration: token.duration
    easing.type: Easing.BezierSpline
    easing.bezierCurve: token.curve
}
