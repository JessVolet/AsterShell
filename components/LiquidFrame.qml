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
            strokeColor: Qt.alpha(frame.theme.colors.outline,0.30)
            strokeWidth: 1
            fillColor: "transparent"
            PathSvg { path: Geometry.homeFramePath(frame.geometry) }
        }
    }
}
