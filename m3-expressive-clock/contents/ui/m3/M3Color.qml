import QtQuick
import "."

ColorAnimation {
    property var token: M3Motion.fastEffects
    duration: token.duration
    easing.type: Easing.BezierSpline
    easing.bezierCurve: token.curve
}
