import QtQuick
import QtQuick.Shapes
import "../motion/FrameGeometry.js" as Geometry

Item {
    id: frame
    required property var theme
    required property var settings
    property Item backdrop
    property bool homeMode: false
    readonly property var geometry: Geometry.geometry(width,height,settings,0)
    GlassSurface {
        anchors.fill: parent
        visible: !frame.homeMode
        pathData: Geometry.framePath(frame.geometry)
        tint: Qt.alpha(frame.theme.glassColor,frame.settings.glassOpacity/100)
        backdrop: frame.backdrop
        blurRadius: frame.settings.blurRadius
        blurActive: frame.settings.blurRadius > 0
    }
    Shape {
        anchors.fill: parent
        visible: frame.homeMode
        ShapePath {
            strokeColor: "transparent"
            fillRule: ShapePath.OddEvenFill
            fillColor: Qt.alpha(frame.theme.colors.surface_container_high,frame.settings.glassOpacity/100)
            PathSvg { path: Geometry.solidFramePath(frame.geometry) }
        }
    }
}
