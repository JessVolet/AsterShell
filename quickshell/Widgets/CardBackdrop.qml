pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Shapes
import QtQuick.Effects
import "../Motion/FrameGeometry.js" as Geometry
import "../Services/SurfaceColors.js" as Surfaces

// The content frame and the wallpaper share stage coordinates. Only the art
// is sampled, so text and controls remain sharp.
Item {
    id: frame
    visible: settings.cardBackgroundEnabled === true
    required property var theme
    required property var settings
    property Item backdrop
    property bool backdropReady: false
    property real headerRight: 0
    property var docks: []
    readonly property var geometry: Object.assign(
        Geometry.geometry(width,height,settings,0), {headerRight: frame.headerRight, docks: frame.docks})
    readonly property string contour: Geometry.contentPath(geometry)
    readonly property bool canBlur: GraphicsInfo.api !== GraphicsInfo.Software
    readonly property bool blurActive: visible && settings.frameMaterial !== "solid" &&
        canBlur && backdropReady && !!backdrop && (settings.blurRadius > 0 || settings.cardXray === true)

    Shape {
        id: mask
        anchors.fill: parent
        visible: false
        layer.enabled: frame.blurActive
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: "transparent"
            fillColor: "white"
            PathSvg { path: frame.contour }
        }
    }
    MultiEffect {
        anchors.fill: parent
        source: frame.backdrop
        visible: frame.blurActive
        blurEnabled: frame.settings.blurRadius > 0
        blurMax: Math.max(2,frame.settings.blurRadius)
        blur: 1
        autoPaddingEnabled: false
        maskEnabled: true
        maskSource: mask
    }
    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: "transparent"
            // Software rendering keeps the tint and opacity without GPU blur.
            fillColor: Qt.alpha(Surfaces.panel(frame.theme,frame.settings),
                frame.settings.frameMaterial === "solid"
                    ? 1 : frame.settings.glassOpacity/100)
            PathSvg { path: frame.contour }
        }
    }
}
