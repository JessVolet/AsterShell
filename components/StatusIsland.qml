import QtQuick
import "../motion/FrameGeometry.js" as Geometry

Item {
    id: island
    required property var theme
    required property var settings
    required property real progress
    property Item backdrop
    readonly property var geometry: Geometry.geometry(width,height,settings,progress)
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
                GraphicsInfo.api === GraphicsInfo.Software ? 1 : 0.94)
            backdrop: island.backdrop
            blurRadius: island.settings.blurRadius
            blurActive: island.progress > 0.01 && island.settings.blurRadius > 0
        }
    }
}
