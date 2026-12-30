pragma ComponentBehavior: Bound
import QtQuick
import "../../Widgets"
import "ControlCenterDockGeometry.js" as Dock

Item {
    id: dock
    required property var theme
    required property var headerBounds
    property Item backdrop
    property real progress: 0
    readonly property var bounds: Dock.bounds(width,height,headerBounds)
    readonly property rect panelRect: Qt.rect(bounds.x,bounds.y,bounds.width,bounds.height)
    anchors.fill: parent
    visible: progress > 0
    GlassSurface {
        anchors.fill: parent
        pathData: Dock.path(dock.bounds,dock.progress)
        tint: Qt.alpha(dock.theme.colors.surface,
            GraphicsInfo.api === GraphicsInfo.Software ? 1 : 0.96)
        backdrop: dock.backdrop
        blurRadius: 24
        blurActive: dock.progress > 0
    }
}
