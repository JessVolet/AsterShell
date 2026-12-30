import QtQuick
import "../Motion/FrameGeometry.js" as Geometry

Item {
    id: island
    required property var theme
    required property var settings
    required property real progress
    property Item backdrop
    property var frameDockRegistry
    property bool joinFrame: true
    readonly property var geometry: Geometry.geometry(width,height,settings,progress)
    // The island owns its animated contour. While open, its panel joins
    // the Frame and temporarily takes precedence over app attachments.
    Item {
        id: islandDockTarget
        x: island.geometry.panel
        y: island.geometry.shoulder
        width: Math.max(0,island.geometry.right-x)
        height: Math.max(0,island.geometry.panelBottom-y)
        visible: island.progress > 0.001
    }
    FrameDock {
        registry: island.frameDockRegistry
        target: islandDockTarget
        side: "top"
        maxGap: 4
        padding: 0
        enabled: island.joinFrame
        exclusive: true
        priority: 100
    }
    Item {
        y: island.geometry.shoulder
        width: parent.width
        height: Math.max(0,parent.height-y)
        clip: true
        visible: island.progress > 0.001
        GlassSurface {
            y: -island.geometry.shoulder
            width: island.width
            height: island.height
            pathData: Geometry.islandPath(island.geometry)
            tint: Qt.alpha(island.theme.colors.surface_container_high,
                GraphicsInfo.api === GraphicsInfo.Software ? 1 : 0.82)
            backdrop: island.backdrop
            blurRadius: 32
            blurActive: island.progress > 0.01
        }
    }
}
