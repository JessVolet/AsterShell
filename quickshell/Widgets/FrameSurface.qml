pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Shapes
import QtQuick.Effects
import "../Motion/FrameGeometry.js" as Geometry
import "../Services/SurfaceColors.js" as Surfaces

// Frame surrounds CardInicio. The panel opening reveals the wallpaper below.
Item {
    id: frame
    required property var theme
    required property var settings
    property Item wallpaper
    property var docks: []
    property real headerRight: 0
    property real actionsLeft: 0
    property bool outlineContour: false
    readonly property var geometry: Object.assign(
        Geometry.geometry(width,height,settings,0), {headerRight: frame.headerRight, actionsLeft: frame.actionsLeft, docks: frame.docks})
    readonly property string contour: Geometry.contentPath(geometry)
    readonly property string surround: "M 0 0 H " + width + " V " + height +
        " H 0 Z " + contour
    // The Frame always samples the global wallpaper, even with blur at zero.
    // Focused game artwork can then change inside the content opening only.
    readonly property bool sampleActive: GraphicsInfo.api !== GraphicsInfo.Software &&
        !!wallpaper && settings.frameOpacity < 100

    Shape {
        id: mask
        anchors.fill: parent
        visible: false
        layer.enabled: frame.sampleActive
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            fillRule: ShapePath.OddEvenFill
            strokeColor: "transparent"
            fillColor: "white"
            PathSvg { path: frame.surround }
        }
    }
    MultiEffect {
        anchors.fill: parent
        source: frame.wallpaper
        visible: frame.sampleActive
        blurEnabled: frame.settings.frameBlurRadius > 0
        blurMax: Math.max(2,frame.settings.frameBlurRadius)
        blur: 1
        autoPaddingEnabled: false
        maskEnabled: true
        maskSource: mask
    }
    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            fillRule: ShapePath.OddEvenFill
            strokeColor: "transparent"
            fillColor: Qt.alpha(Surfaces.frame(frame.theme,frame.settings),
                                frame.settings.frameOpacity/100)
            PathSvg { path: frame.surround }
        }
    }
    Shape {
        anchors.fill: parent
        visible: frame.outlineContour
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            fillColor: "transparent"
            strokeColor: Qt.alpha(frame.theme.colors.primary,0.38)
            strokeWidth: 1.5
            joinStyle: ShapePath.RoundJoin
            PathSvg { path: frame.contour }
        }
    }
}
