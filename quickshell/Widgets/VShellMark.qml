import QtQuick
import QtQuick.Shapes

Item {
    id: mark
    required property var theme
    implicitWidth: 140
    implicitHeight: 140
    Rectangle {
        anchors.fill: parent
        radius: width * 0.25
        color: mark.theme.colors.primary_container
    }
    Shape {
        width: 100
        height: 100
        scale: Math.min(mark.width,mark.height) * 0.68 / 100
        anchors.centerIn: parent
        ShapePath {
            strokeColor: "transparent"
            fillColor: mark.theme.colors.on_primary_container
            PathSvg { path: "M 3 15 L 26 15 L 52 69 L 78 15 L 98 15 L 60 88 L 44 88 Z" }
        }
        ShapePath {
            strokeColor: "transparent"
            fillColor: mark.theme.colors.tertiary
            PathSvg { path: "M 31 15 L 42 15 L 57 47 L 51 60 Z" }
        }
    }
}
