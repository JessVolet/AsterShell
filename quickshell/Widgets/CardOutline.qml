import QtQuick
import QtQuick.Shapes
import "../Motion/FrameGeometry.js" as Geometry

Item {
    id: frame
    required property var theme
    required property var settings
    // Right edge of the optional title extension, in frame coordinates.
    property real headerRight: 0
    property var docks: []
    readonly property var geometry: Object.assign(Geometry.geometry(width,height,settings,0),
                                                  {headerRight: frame.headerRight, docks: frame.docks})
    // Only the edge belongs here. The panel tint is drawn by CardBackdrop;
    // the area outside the contour must remain transparent to the wallpaper.
    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            fillColor: "transparent"
            strokeColor: Qt.alpha(frame.theme.colors.primary, 0.38)
            strokeWidth: 1.5
            joinStyle: ShapePath.RoundJoin
            PathSvg { path: Geometry.contentPath(frame.geometry) }
        }
    }
}
