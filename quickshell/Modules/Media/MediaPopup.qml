pragma ComponentBehavior: Bound
import QtQuick
import "../../Services/System"
import "../../Widgets"

Item {
    id: popup
    required property var theme
    required property var services
    required property real progress
    required property real rightInset
    signal closeRequested()
    signal audioSettingsRequested()
    opacity: progress

    Rectangle {
        anchors.fill: parent
        color: Qt.alpha(popup.theme.colors.scrim,0.22*popup.progress)
        MouseArea { anchors.fill: parent; onClicked: popup.closeRequested() }
    }
    MediaSession {
        id: session
        services: popup.services
        active: popup.visible
    }
    Rectangle {
        id: surface
        anchors.right: parent.right; anchors.rightMargin: popup.rightInset
        y: 88-8*(1-popup.progress)
        width: Math.min(576,parent.width-2*popup.rightInset)
        height: 350; radius: 28
        color: popup.theme.colors.surface
        border.color: popup.theme.colors.outline_variant
        MouseArea { anchors.fill: parent }
        Text {
            x: 18; y: 15
            text: "Reproductor"
            color: popup.theme.colors.on_surface
            font.pixelSize: 22; font.weight: Font.DemiBold
        }
        ActionChip {
            anchors.right: parent.right; anchors.rightMargin: 14; y: 8
            theme: popup.theme; icon: "close"; label: "Cerrar"
            onTriggered: popup.closeRequested()
        }
        MediaPlayer {
            x: 12; y: 58; width: parent.width-24; height: 272
            visible: popup.services.simulated ? !!popup.services.simulatedMedia && popup.services.simulatedMedia.available : !!popup.services.player
            ink: popup.theme.overlayColors; theme: popup.theme; session: session
            onCollapseRequested: popup.closeRequested()
        }
        Column {
            visible: popup.services.simulated ? !popup.services.simulatedMedia || !popup.services.simulatedMedia.available : !popup.services.player
            x: 20; y: 86; spacing: 16
            Text {
                text: "No hay ningún reproductor activo."
                color: popup.theme.colors.on_surface_variant
                font.pixelSize: 17
            }
            ActionChip {
                theme: popup.theme; icon: "volume"; label: "Ajustes de audio"
                onTriggered: popup.audioSettingsRequested()
            }
        }
    }
}
