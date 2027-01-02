import QtQuick
import QtQuick.Shapes
import "shapes.js" as S
Item {
    id: r
    property string name: "circle"
    property color color: "white"
    property var custom: null
    property int renderer: Shape.CurveRenderer
    readonly property var s: custom || S.all[name] || S.all["circle"]
    readonly property real sw: s && s.w > 0 ? s.w : 100
    readonly property real sh: s && s.h > 0 ? s.h : 100
    readonly property string pathData: s && typeof s.d === "string" ? s.d : ""
    Shape {
        id: shp
        visible: r.width > 0 && r.height > 0 && r.pathData.length > 0
        width: r.sw; height: r.sh
        readonly property bool presized: r.renderer === Shape.GeometryRenderer
        preferredRendererType: r.renderer
        transform: [ Translate { y: (r.s && r.s.oy) || 0 }, Scale { xScale: shp.presized ? 1 : r.width / r.sw; yScale: shp.presized ? 1 : r.height / r.sh } ]
        ShapePath { scale: shp.presized ? Qt.size(r.width / r.sw, r.height / r.sh) : Qt.size(1, 1); strokeWidth: -1; fillColor: r.color; fillRule: ShapePath.WindingFill; PathSvg { path: r.pathData } }
    }
}
