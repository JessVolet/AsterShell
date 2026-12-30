pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Shapes

Item {
    id: shape
    required property var paths
    required property color tint
    property real iconSize: Math.min(width, height)
    Item {
        width: 24; height: 24
        anchors.centerIn: parent
        scale: shape.iconSize / 24
        Repeater {
            model: shape.paths
            delegate: Shape {
                id: iconPath
                required property var modelData
                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    strokeColor: "transparent"
                    fillColor: shape.tint
                    fillRule: iconPath.modelData.odd ? Qt.OddEvenFill : Qt.WindingFill
                    PathSvg { path: iconPath.modelData.d }
                }
            }
        }
    }
}
