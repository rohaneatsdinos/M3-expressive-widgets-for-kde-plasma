import QtQuick
import "."

// Sideways entrance, 0 (away) to 1 (in place), on the default spatial spring.
M3Spring {
    property bool shown: false
    target: shown ? 1 : 0
}
