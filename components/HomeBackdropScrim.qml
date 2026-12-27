import QtQuick

// Keep the header and footer readable while leaving the wallpaper visible.
Item {
    id: scrim
    required property var theme
    Rectangle {
        width: parent.width; height: Math.min(148,parent.height/3)
        gradient: Gradient {
            GradientStop { position: 0; color: Qt.alpha(scrim.theme.colors.surface,0.97) }
            GradientStop { position: 0.60; color: Qt.alpha(scrim.theme.colors.surface,0.84) }
            GradientStop { position: 1; color: Qt.alpha(scrim.theme.colors.surface,0) }
        }
    }
    Rectangle {
        anchors.bottom: parent.bottom
        width: parent.width; height: Math.min(92,parent.height/4)
        gradient: Gradient {
            GradientStop { position: 0; color: Qt.alpha(scrim.theme.colors.surface,0) }
            GradientStop { position: 1; color: Qt.alpha(scrim.theme.colors.surface,0.94) }
        }
    }
}
