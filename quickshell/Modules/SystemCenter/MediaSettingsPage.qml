pragma ComponentBehavior: Bound
import QtQuick
import "../../Services/System"
import "../../Widgets"

// C19: MPRIS playback controls for the player exposed by SystemData/PlayerService.
// MediaSession owns the adapter contract (capabilities, seek, commands and simulation).
Item {
    id: page
    required property var theme
    // SystemData is the shared facade in SystemCenter. `services` mirrors the
    // MediaSession contract so the page also works with a standalone adapter.
    property var systemData: null
    property var services: systemData || fallbackServices
    property bool reduceMotion: false
    property bool showBack: true
    readonly property bool motionReduced: reduceMotion || !!theme.reduceMotion
    readonly property bool available: session.simulated
        ? !!session.simulatedMedia && session.simulatedMedia.available
        : !session.demo
    readonly property string sourceLabel: session.sourceName || (session.simulated ? "Simulador local" : "MPRIS")
    readonly property string stateLabel: page.available
        ? (session.playing ? "Reproduciendo" : "En pausa")
        : "Sin reproducción"
    readonly property string albumText: String(page.services.trackAlbum || "")
    readonly property bool hasArt: page.available && String(session.artUrl).length > 0
    signal backRequested()

    // Safe facade when the page is previewed without SystemData.
    QtObject {
        id: fallbackServices
        property bool simulated: false
        property var player: null
        property var simulatedMedia: null
        property string trackTitle: ""
        property string trackArtist: ""
        property string trackAlbum: ""
        property bool audioAvailable: false
        property real volume: 0
        property bool muted: true
        function setVolume(value) {}
    }

    MediaSession {
        id: session
        services: page.services
        active: page.visible
    }

    onVisibleChanged: if (visible) session.sample()

    SettingsFlickable {
        id: scroll
        anchors.fill: parent
        anchors.margins: 24
        reduceMotion: page.motionReduced
        contentWidth: width
        contentHeight: body.implicitHeight + 24
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        Column {
            id: body
            width: scroll.width
            spacing: 14

            Row {
                width: parent.width
                spacing: 12

                ActionChip {
                    id: backChip
                    visible: page.showBack
                    theme: page.theme
                    label: "Volver"
                    onTriggered: page.backRequested()
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.max(1, parent.width - (backChip.visible ? backChip.width + parent.spacing : 0))
                    text: "Reproducción"
                    color: page.theme.colors.on_surface
                    font.pixelSize: 30
                    font.weight: Font.Bold
                    elide: Text.ElideRight
                }
            }

            Text {
                width: parent.width
                text: "Controla el reproductor MPRIS activo. Solo se habilitan las acciones que el reproductor anuncia como disponibles."
                color: page.theme.colors.on_surface_variant
                font.pixelSize: 15
                wrapMode: Text.WordWrap
            }

            Rectangle {
                visible: !page.available
                width: parent.width
                height: emptyBody.implicitHeight + 32
                radius: 20
                color: page.theme.colors.surface_container

                Column {
                    id: emptyBody
                    anchors.fill: parent
                    anchors.margins: 16
                    spacing: 6

                    Text {
                        width: parent.width
                        text: "No hay ningún reproductor activo"
                        color: page.theme.colors.on_surface
                        font.pixelSize: 20
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                    }
                    Text {
                        width: parent.width
                        text: session.simulated
                            ? "El simulador local no está reproduciendo contenido compatible."
                            : "Abre música o vídeo en una aplicación compatible con MPRIS para controlarlo desde aquí."
                        color: page.theme.colors.on_surface_variant
                        font.pixelSize: 14
                        wrapMode: Text.WordWrap
                    }
                }
            }

            Rectangle {
                id: playerCard
                visible: page.available
                width: parent.width
                height: playerBody.implicitHeight + 32
                radius: 20
                color: page.theme.colors.surface_container

                Column {
                    id: playerBody
                    anchors.fill: parent
                    anchors.margins: 16
                    spacing: 14

                    Row {
                        width: parent.width
                        spacing: 16

                        Item {
                            width: 88
                            height: 88

                            Rectangle {
                                anchors.fill: parent
                                radius: width / 2
                                color: page.theme.colors.surface_container_high
                            }
                            Glyph {
                                anchors.centerIn: parent
                                width: 34
                                height: 34
                                visible: !page.hasArt
                                name: "audio"
                                tint: page.theme.colors.on_surface_variant
                            }
                            AlbumArt {
                                anchors.fill: parent
                                visible: page.hasArt
                                ink: page.theme.controlColors
                                source: page.hasArt ? session.artUrl : ""
                                softwareSource: page.hasArt ? session.softwareArt : ""
                                playing: session.playing
                                reduceMotion: page.motionReduced
                            }
                        }

                        Column {
                            width: Math.max(1, parent.width - 88 - parent.spacing)
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 4

                            Text {
                                width: parent.width
                                text: page.sourceLabel + " · " + page.stateLabel
                                color: page.theme.colors.primary
                                font.pixelSize: 13
                                font.weight: Font.DemiBold
                                elide: Text.ElideRight
                                textFormat: Text.PlainText
                            }
                            Text {
                                width: parent.width
                                text: session.title || "Sin título"
                                color: page.theme.colors.on_surface
                                font.pixelSize: 21
                                font.weight: Font.DemiBold
                                elide: Text.ElideRight
                                textFormat: Text.PlainText
                            }
                            Text {
                                width: parent.width
                                text: session.artist || "Artista desconocido"
                                color: page.theme.colors.on_surface_variant
                                font.pixelSize: 15
                                elide: Text.ElideRight
                                textFormat: Text.PlainText
                            }
                            Text {
                                width: parent.width
                                visible: text.length > 0
                                text: page.albumText
                                color: page.theme.colors.on_surface_variant
                                font.pixelSize: 13
                                elide: Text.ElideRight
                                textFormat: Text.PlainText
                            }
                        }
                    }

                    WaveSeekBar {
                        width: parent.width
                        height: 42
                        ink: page.theme.controlColors
                        position: session.position
                        duration: session.duration
                        playing: session.playing
                        reduceMotion: page.motionReduced
                        available: session.seekable && session.duration > 0
                        onSeekRequested: function(seconds) { session.seek(seconds) }
                    }

                    Text {
                        width: parent.width
                        visible: session.duration > 0 && !session.seekable
                        text: "Este reproductor no permite cambiar la posición."
                        color: page.theme.colors.on_surface_variant
                        font.pixelSize: 13
                        wrapMode: Text.WordWrap
                    }

                    Item {
                        width: parent.width
                        height: transport.height

                        TransportControls {
                            id: transport
                            anchors.horizontalCenter: parent.horizontalCenter
                            ink: page.theme.controlColors
                            session: session
                        }
                    }

                    Item {
                        width: parent.width
                        height: extras.visible ? extras.height : 0

                        Row {
                            id: extras
                            anchors.horizontalCenter: parent.horizontalCenter
                            spacing: 8
                            visible: session.shuffleAvailable || session.repeatAvailable

                            MediaButton {
                                visible: session.shuffleAvailable
                                width: 40
                                height: 36
                                ink: page.theme.controlColors
                                symbol: "shuffle"
                                label: "Aleatorio"
                                available: session.shuffleAvailable
                                selected: session.shuffled
                                onTriggered: session.command("shuffle")
                            }
                            MediaButton {
                                visible: session.repeatAvailable
                                width: 40
                                height: 36
                                ink: page.theme.controlColors
                                symbol: "repeat"
                                label: "Repetir pista"
                                available: session.repeatAvailable
                                selected: session.repeated
                                onTriggered: session.command("repeat")
                            }
                        }
                    }

                    Text {
                        width: parent.width
                        text: "Las capacidades no anunciadas por el reproductor permanecen desactivadas. El volumen y los dispositivos de audio se ajustan en Audio."
                        color: page.theme.colors.on_surface_variant
                        font.pixelSize: 13
                        wrapMode: Text.WordWrap
                    }
                }
            }
        }
    }
}
