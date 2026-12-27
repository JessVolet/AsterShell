pragma ComponentBehavior: Bound
import QtQuick
import "../Services/System"
import "../Motion/FrameGeometry.js" as Geometry

Item {
    id: island
    required property var theme
    required property var settings
    required property var services
    signal playerRequested()
    readonly property var geometry: Geometry.geometry(width,height,settings,0)

    MediaSession {
        id: session
        services: island.services
        active: island.visible && !!island.services.player
    }
    Item {
        id: strip
        x: island.geometry.tab-16
        y: 82
        width: island.geometry.right-x-16
        height: 48
        Rectangle {
            anchors.fill: parent
            radius: height/2
            color: Qt.alpha(island.theme.colors.surface_container,0.96)
        }
        CompactMediaPlayer {
            anchors.fill: parent
            visible: !!island.services.player
            ink: island.theme.overlayColors
            session: session
            expandable: true
            onExpandRequested: island.playerRequested()
        }
        Rectangle {
            anchors.fill: parent
            visible: !island.services.player
            radius: 16
            color: Qt.alpha(island.theme.colors.primary,0.09)
            Glyph {
                x: 14; anchors.verticalCenter: parent.verticalCenter
                name: "audio"; tint: island.theme.colors.primary
                width: 22; height: 22
            }
            Text {
                x: 46; anchors.verticalCenter: parent.verticalCenter
                text: "Sin reproducción"
                color: island.theme.colors.on_surface_variant
                font.pixelSize: 15
            }
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: island.playerRequested()
            }
        }
    }
}
