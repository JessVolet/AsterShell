pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Shapes
import QtQuick.Effects
import "../Motion/FrameGeometry.js" as Geometry

// Application artwork belongs inside the content area of the shell.
Item {
    id: content
    required property var settings
    required property Item artwork
    property real headerRight: 0
    property var docks: []
    property real actionsLeft: 0
    property bool active: true
    readonly property var geometry: Object.assign(
        Geometry.geometry(width,height,settings,0), {headerRight: content.headerRight, actionsLeft: content.actionsLeft, docks: content.docks})
    visible: active && GraphicsInfo.api !== GraphicsInfo.Software
    Shape {
        id: mask
        anchors.fill: parent
        visible: false
        layer.enabled: content.active
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: "transparent"
            fillColor: "white"
            PathSvg { path: Geometry.contentPath(content.geometry) }
        }
    }
    MultiEffect {
        anchors.fill: parent
        source: content.artwork
        maskEnabled: true
        maskSource: mask
        autoPaddingEnabled: false
    }
}
