pragma ComponentBehavior: Bound
import Quickshell
import QtQuick
import "quickshell/Services/Theme"

// A small interactive scene for testing the nested compositor and game overlay.
FloatingWindow {
    id: game
    title: "Aster · Juego de prueba"
    fullscreen: true
    Theme { id: theme }
    color: theme.colors.surface
    Item {
        id: scene
        anchors.fill: parent
        focus: true
        property real px: width/2
        property real py: height/2
        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                GradientStop { position: 0; color: theme.colors.primary_container }
                GradientStop { position: 1; color: theme.colors.surface }
            }
        }
        Repeater {
            model: 12
            Rectangle {
                required property int index
                width: 80 + index*12; height: width; radius: width/2
                x: (index*173) % Math.max(1, scene.width-width)
                y: (index*113) % Math.max(1, scene.height-height)
                color: theme.colors.primary; opacity: 0.12
            }
        }
        Rectangle {
            x: scene.px-28; y: scene.py-28
            width: 56; height: 56; radius: 18
            color: theme.colors.primary
            Behavior on x { NumberAnimation { duration: 100 } }
            Behavior on y { NumberAnimation { duration: 100 } }
        }
        Text {
            x: 32; y: 32
            text: "Juego de prueba · mueve la figura con las flechas"
            color: theme.colors.on_surface; font.pixelSize: 22
        }
        Keys.onPressed: function(event) {
            if (event.key === Qt.Key_Left) px = Math.max(28, px-32)
            else if (event.key === Qt.Key_Right) px = Math.min(width-28, px+32)
            else if (event.key === Qt.Key_Up) py = Math.max(28, py-32)
            else if (event.key === Qt.Key_Down) py = Math.min(height-28, py+32)
            else return
            event.accepted = true
        }
    }
}
