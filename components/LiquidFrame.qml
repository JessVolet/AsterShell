import QtQuick
import QtQuick.Shapes
import "../motion/FrameGeometry.js" as Geometry

Item {
    id: frame
    required property var theme
    required property var settings
    readonly property var geometry: Geometry.geometry(width,height,settings,0)
    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: "transparent"
            fillRule: ShapePath.OddEvenFill
            fillColor: Qt.alpha(frame.theme.colors.surface_container_high,frame.settings.glassOpacity/100)
            PathSvg { path: Geometry.solidFramePath(frame.geometry) }
        }
    }
}
