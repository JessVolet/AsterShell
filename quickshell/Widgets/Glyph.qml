pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Shapes
import "IconPaths.js" as Icons

// Vector icons inherit their color from the owning control.
Item {
    id: icon
    required property string name
    required property color tint
    property real iconSize: Math.min(width,height)
    property bool decorative: true
    Accessible.ignored: decorative
    Item {
        width: 24; height: 24
        anchors.centerIn: parent
        scale: icon.iconSize/24
        Repeater {
            model: Icons.paths[icon.name] || []
            delegate: Shape {
                id: iconPath
                required property string modelData
                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    strokeColor: "transparent"
                    fillColor: icon.tint
                    PathSvg { path: iconPath.modelData }
                }
            }
        }
    }
}
