import QtQuick
import "../Motion/ContainerGeometry.js" as Geometry

// Geometry is constrained to the host and can reverse at any progress.
Item {
    id: morph
    required property rect sourceRect
    required property size destinationSize
    required property real progress
    required property var theme
    property real margin: 24
    property string horizontalDirection: "auto"
    property string verticalDirection: "auto"
    readonly property rect bounds: Qt.rect(margin, margin,
        Math.max(0, (parent ? parent.width : 0)-2*margin),
        Math.max(0, (parent ? parent.height : 0)-2*margin))
    readonly property rect targetRect: Geometry.destination(sourceRect, bounds, destinationSize,
        horizontalDirection, verticalDirection, Qt.rect(0, 0, -1, -1))
    readonly property real p: Math.max(0, Math.min(1, progress))
    default property alias content: contentHost.data

    x: sourceRect.x + (targetRect.x-sourceRect.x)*p
    y: sourceRect.y + (targetRect.y-sourceRect.y)*p
    width: sourceRect.width + (targetRect.width-sourceRect.width)*p
    height: sourceRect.height + (targetRect.height-sourceRect.height)*p
    visible: p > 0
    Rectangle {
        anchors.fill: parent
        radius: 24+8*morph.p
        color: morph.theme.colors.surface_container
        border.color: morph.theme.colors.outline_variant
    }
    Item {
        id: contentHost
        width: morph.targetRect.width
        height: morph.targetRect.height
        readonly property real fitScale: width > 0 && height > 0
            ? Math.min(morph.width/width, morph.height/height) : 1
        x: (morph.width-width*fitScale)/2
        y: (morph.height-height*fitScale)/2
        opacity: Math.max(0, (morph.p-0.55)/0.45)
        enabled: morph.p >= 0.95
        transform: Scale {
            origin.x: 0; origin.y: 0
            xScale: contentHost.fitScale
            yScale: contentHost.fitScale
        }
    }
}
