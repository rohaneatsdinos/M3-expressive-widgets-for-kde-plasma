import QtQuick

// Text placed by its baseline, so positions hold with any font
Text {
    property real line: 0
    property real size: 10

    y: line - baselineOffset
    font.family: "Google Sans"
    font.pixelSize: Math.max(1, Math.round(size))
    textFormat: Text.PlainText
}
