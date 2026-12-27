import QtQuick
import "../motion/FrameGeometry.js" as Geometry

Item {
    id: island
    required property var theme
    required property var settings
    required property real progress
    property Item backdrop
    readonly property var geometry: Geometry.geometry(width,height,settings,progress)
    GlassSurface {
        anchors.fill: parent
        // The closed tab is already part of LiquidFrame.
        visible: island.progress > 0.001
        pathData: Geometry.islandPath(island.geometry)
        tint: Qt.alpha(island.theme.appearance === "amoled" ? island.theme.colors.surface :
                     Qt.tint(island.theme.colors.surface,
                     Qt.alpha(island.theme.colors.secondary_container,0.10)),
                     GraphicsInfo.api === GraphicsInfo.Software ? 1 : 0.92)
        backdrop: island.backdrop
        blurRadius: island.settings.blurRadius
        blurActive: island.progress > 0.01 && island.settings.blurRadius > 0
    }
}
