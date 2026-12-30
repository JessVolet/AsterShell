pragma ComponentBehavior: Bound
import QtQuick
import "../../../Services/System"
import "."
import "../../../Widgets"

ElementContent {
    id: card
    handlesInput: showControls
    readonly property bool showControls: (services.simulated ? !!services.simulatedMedia && services.simulatedMedia.available : !!services.player) && width >= 220 && height >= 80
    readonly property bool expanded: showControls && width >= 380 && height >= 200
    MediaSession {
        id: mediaSession
        services: card.services
        active: card.visible && card.showControls
    }
    InfoCard {
        anchors.fill: parent
        visible: !card.showControls
        element: card.element; services: card.services; theme: card.theme; frameSettings: card.frameSettings
        heading: "Música"; glyph: "audio"
        valueText: pageIndex === 0 ? services.trackTitle || "Sin reproducción" : services.trackArtist || "Artista desconocido"
        detail: pageIndex === 0 ? services.trackArtist || "No hay reproductor activo" : services.trackAlbum || "Álbum desconocido"
        function pageCount() { return services.trackTitle && services.trackArtist ? 2 : 1 }
    }
    CompactMediaPlayer {
        anchors.fill: parent; anchors.margins: 4
        visible: card.showControls && !card.expanded
        ink: card.theme.overlayColors
        session: mediaSession
        expandable: true
        onExpandRequested: card.actionRequested("media",{})
    }
    MediaPlayer {
        anchors.fill: parent; anchors.margins: 4
        visible: card.expanded
        ink: card.theme.overlayColors; theme: card.theme; session: mediaSession
        embedded: true
    }
}
