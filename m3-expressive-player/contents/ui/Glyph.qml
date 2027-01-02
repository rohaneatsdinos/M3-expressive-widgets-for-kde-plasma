import QtQuick
import QtQuick.Shapes
// Material Symbols (outlined), Apache License 2.0
// Converted to pure M/L/C/Z paths with degenerate zero-area subpaths removed for clean Qt 6 CurveRenderer output.
Item {
    id: g
    property string kind
    property color color
    // Optical centring, in units of the 24 grid: halfway between centring the outline's
    // bounds and centring its weight, so lopsided icons don't look pushed to one side
    readonly property var nudges: ({ "next": [0.22, 0], "note": [0.07, -0.37], "phone": [-0.36, 0.14], "play": [-0.56, 0], "prev": [-0.22, 0], "screen": [0, -0.52], "lyrics": [-0.08, 1.42] })
    readonly property var nudge: nudges[kind] || [0, 0]
    transform: Translate { x: g.nudge[0] * g.width / 24; y: g.nudge[1] * g.height / 24 }
    readonly property string lyricsPath: "M 2 22 L 2 4 C 2 3.447 2.197 2.977 2.59 2.59 C 2.983 2.203 3.453 2.007 4 2 L 15 2 C 15.553 2 16.023 2.197 16.41 2.59 C 16.797 2.983 16.993 3.453 17 4 L 17 4.42 C 16.6 4.607 16.233 4.833 15.9 5.1 C 15.567 5.367 15.267 5.667 15 6 L 15 4 L 4 4 L 4 17.18 L 5.18 16 L 15 16 L 15 12 C 15.267 12.333 15.567 12.633 15.9 12.9 C 16.233 13.167 16.6 13.393 17 13.58 L 17 16 C 17 16.547 16.803 17.017 16.41 17.41 C 16.017 17.803 15.547 18 15 18 L 6 18 L 2 22 Z M 6 14 L 10 14 L 10 12 L 6 12 L 6 14 Z M 19 12 C 18.167 12 17.457 11.707 16.87 11.12 C 16.283 10.533 15.993 9.827 16 9 C 16.007 8.173 16.3 7.463 16.88 6.87 C 17.46 6.277 18.167 5.987 19 6 C 19.187 6 19.363 6.017 19.53 6.05 C 19.697 6.083 19.853 6.127 20 6.18 L 20 1 L 24 1 L 24 3 L 22 3 L 22 9 C 22 9.833 21.707 10.543 21.12 11.13 C 20.533 11.717 19.827 12.007 19 12 Z M 6 11 L 13 11 L 13 9 L 6 9 L 6 11 Z M 6 8 L 13 8 L 13 6 L 6 6 L 6 8 Z"
    readonly property var paths: ({
        "next": "M 16.5 18 L 16.5 6 L 18.5 6 L 18.5 18 L 16.5 18 Z M 5.5 18 L 5.5 6 L 14.5 12 L 5.5 18 Z M 7.5 14.25 L 10.9 12 L 7.5 9.75 L 7.5 14.25 Z",
        "note": "M 7.18 19.83 C 6.393 19.043 6 18.1 6 17 C 6 15.9 6.393 14.957 7.18 14.17 C 7.967 13.383 8.907 12.993 10 13 C 10.387 13 10.74 13.047 11.06 13.14 C 11.38 13.233 11.693 13.37 12 13.55 L 12 3 L 18 3 L 18 7 L 14 7 L 14 17 C 14 18.1 13.61 19.04 12.83 19.82 C 12.05 20.6 11.107 20.993 10 21 C 8.893 21.007 7.953 20.617 7.18 19.83 Z",
        "pause": "M 13 19 L 13 5 L 19 5 L 19 19 L 13 19 Z M 5 19 L 5 5 L 11 5 L 11 19 L 5 19 Z M 15 17 L 17 17 L 17 7 L 15 7 L 15 17 Z M 7 17 L 9 17 L 9 7 L 7 7 L 7 17 Z",
        "phone": "M 7 23 C 6.453 23 5.983 22.803 5.59 22.41 C 5.197 22.017 5 21.547 5 21 L 5 3 C 5 2.447 5.197 1.977 5.59 1.59 C 5.983 1.203 6.453 1.007 7 1 L 17 1 C 17.547 1 18.017 1.197 18.41 1.59 C 18.803 1.983 19 2.453 19 3 L 19 6.1 C 19.3 6.22 19.543 6.403 19.73 6.65 C 19.917 6.897 20.007 7.18 20 7.5 L 20 9.5 C 20 9.813 19.91 10.097 19.73 10.35 C 19.55 10.603 19.307 10.787 19 10.9 L 19 21 C 19 21.547 18.803 22.017 18.41 22.41 C 18.017 22.803 17.547 23 17 23 L 7 23 Z M 7 21 L 17 21 L 17 3 L 7 3 L 7 21 Z M 12.71 5.71 C 12.903 5.523 13 5.287 13 5 C 13 4.713 12.903 4.477 12.71 4.29 C 12.517 4.103 12.28 4.007 12 4 C 11.72 3.993 11.483 4.09 11.29 4.29 C 11.097 4.49 11 4.727 11 5 C 11 5.273 11.097 5.51 11.29 5.71 C 11.483 5.91 11.72 6.007 12 6 C 12.28 5.993 12.517 5.897 12.71 5.71 Z",
        "play": "M 8 19 L 8 5 L 19 12 L 8 19 Z M 10 15.35 L 15.25 12 L 10 8.65 L 10 15.35 Z",
        "prev": "M 5.5 18 L 5.5 6 L 7.5 6 L 7.5 18 L 5.5 18 Z M 18.5 18 L 9.5 12 L 18.5 6 L 18.5 18 Z M 16.5 14.25 L 16.5 9.75 L 13.1 12 L 16.5 14.25 Z",
        "screen": "M 1 21 L 1 19 L 23 19 L 23 21 L 1 21 Z M 4 18 C 3.453 18 2.983 17.803 2.59 17.41 C 2.197 17.017 2 16.547 2 16 L 2 5 C 2 4.447 2.197 3.977 2.59 3.59 C 2.983 3.203 3.453 3.007 4 3 L 20 3 C 20.553 3 21.023 3.197 21.41 3.59 C 21.797 3.983 21.993 4.453 22 5 L 22 16 C 22 16.547 21.803 17.017 21.41 17.41 C 21.017 17.803 20.547 18 20 18 L 4 18 Z M 4 16 L 20 16 L 20 5 L 4 5 L 4 16 Z"
    })
    ShapeItem {
        anchors.fill: parent
        visible: g.kind !== "lyrics"
        color: g.color
        custom: ({ w: 24, h: 24, d: g.paths[g.kind] || "" })
    }
    // Qt's curve renderer leaves a slit in this icon's note, so it uses the geometry renderer
    ShapeItem {
        anchors.fill: parent
        visible: g.kind === "lyrics"
        color: g.color
        renderer: Shape.GeometryRenderer
        layer.enabled: visible && width > 0
        layer.samples: 4
        layer.smooth: true
        custom: ({ w: 24, h: 24, d: g.lyricsPath })
    }
}
