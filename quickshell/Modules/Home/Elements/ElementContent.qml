import QtQuick
import "../../../Services/DesignTokens.js" as Design

// Extension contract. Content is drawn directly at the scene's resolution.
Item {
    id: content
    property var element: ({options:{},style:{}})
    property var services
    property var theme
    property real renderScale: 1
    property bool handlesInput: false
    signal actionRequested(string action, var payload)
    readonly property var options: element.options || ({})
    readonly property var style: element.style || ({})
    readonly property real cornerRadius: Math.max(8,Math.min(40,Number(style.radius) || 26))
    readonly property color accent: /^#[0-9a-fA-F]{6}$/.test(style.accent || "")
        ? style.accent : theme.colors.primary
    readonly property color backgroundColor: /^#[0-9a-fA-F]{6}$/.test(style.background || "")
        ? style.background : element.type === "library" ? theme.featureSurface : theme.colors.surface_container_low
    readonly property color foreground: /^#[0-9a-fA-F]{6}$/.test(style.background || "")
        ? Design.foreground(backgroundColor, ["#000000", "#ffffff"])
        : element.type === "library" ? theme.featureText : theme.colors.on_surface
    readonly property color secondaryForeground: Design.contrast(backgroundColor,theme.colors.on_surface_variant) >= 4.5
        ? theme.colors.on_surface_variant : foreground
    property int pageIndex: 0
    readonly property int intervalSeconds: Math.max(1,Math.min(3600,Number(options.interval) || 5))
    function pageCount() { return 1 }
    Timer {
        interval: content.intervalSeconds*1000
        running: content.visible && content.pageCount() > 1
        repeat: true
        onTriggered: content.pageIndex = (content.pageIndex+1)%content.pageCount()
    }
}
