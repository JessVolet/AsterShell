pragma ComponentBehavior: Bound
import QtQuick

Item {
    id: media
    required property var ink
    required property var session
    required property var theme
    property bool showVolume: false
    property bool embedded: false
    signal collapseRequested()
    readonly property real artSize: Math.max(0,Math.min(height-32,width*(embedded ? 0.30 : 0.40)))
    readonly property bool extras: !embedded || height >= 225
    readonly property real controlsY: embedded ? Math.max(78,Math.min(149,height-76-(extras ? 32 : 0))) : 149
    readonly property real seekY: embedded ? controlsY-42 : 99
    readonly property real contentX: 16+artSize+18
    readonly property real contentWidth: Math.max(0,width-contentX-20)

    AudioPulseBorder {
        anchors.fill: parent
        z: 3
        session: media.session; ink: media.ink
    }

    ArtworkBackdrop {
        anchors.fill: parent
        ink: media.ink; artUrl: media.session.artUrl; softwareSource: media.session.softwareBlur
        tintOpacity: 0.84
    }
    Rectangle {
        anchors.fill: parent; radius: 26; color: "transparent"
        border.color: media.ink.outline
    }
    AlbumArt {
        x: 16; anchors.verticalCenter: parent.verticalCenter
        width: media.artSize; height: width
        ink: media.ink; source: media.session.artUrl; softwareSource: media.session.softwareArt
        playing: media.session.playing; reduceMotion: media.theme.reduceMotion
    }
    Item {
        x: media.contentX; y: 15; width: media.contentWidth; height: parent.height-30
        Text {
            x: 0; y: 3; width: parent.width
            text: "Escuchando en · " + media.session.sourceName
            color: media.ink.secondary; font.pixelSize: 12
            elide: Text.ElideRight; textFormat: Text.PlainText
        }
        Text {
            x: 0; y: media.embedded ? 19 : 35; width: parent.width
            text: media.session.title; color: media.ink.text
            font.pixelSize: 20; font.weight: Font.DemiBold
            elide: Text.ElideRight; textFormat: Text.PlainText
        }
        Text {
            x: 0; y: media.embedded ? 45 : 66; width: parent.width
            text: media.session.artist; color: media.ink.secondary
            font.pixelSize: 14; elide: Text.ElideRight; textFormat: Text.PlainText
        }
        WaveSeekBar {
            x: 0; y: media.seekY; width: parent.width; height: 42
            ink: media.ink; position: media.session.position; duration: media.session.duration
            playing: media.session.playing
            reduceMotion: media.theme.reduceMotion
            available: media.session.seekable
            onSeekRequested: function(seconds) { media.session.seek(seconds) }
        }
        TransportControls {
            anchors.horizontalCenter: parent.horizontalCenter
            y: media.controlsY; ink: media.ink; session: media.session
            compact: media.embedded && media.contentWidth < 220
        }
        TouchSlider {
            x: 0; y: media.controlsY+44; width: Math.max(0,parent.width-42); height: 40
            visible: media.showVolume && media.extras
            theme: media.theme; ink: media.ink; value: media.session.volume; available: media.session.volumeAvailable
            onChanged: function(value) { media.session.setVolume(value) }
        }
        MediaButton {
            x: parent.width-36; y: media.controlsY+48; width: 36; height: 32; ink: media.ink
            visible: media.showVolume && media.extras; symbol: "volume"; label: "Cerrar volumen"; selected: true
            onTriggered: media.showVolume=false
        }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            y: media.controlsY+48; spacing: 6; visible: !media.showVolume && media.extras
            MediaButton {
                width: 36; height: 32; ink: media.ink
                symbol: "shuffle"; label: "Aleatorio"; selected: media.session.shuffled
                available: media.session.shuffleAvailable
                onTriggered: media.session.command("shuffle")
            }
            MediaButton {
                width: 36; height: 32; ink: media.ink
                symbol: "repeat"; label: "Repetir pista"; selected: media.session.repeated
                available: media.session.repeatAvailable
                onTriggered: media.session.command("repeat")
            }
            MediaButton {
                width: 36; height: 32; ink: media.ink
                symbol: "volume"; label: "Volumen"; selected: media.showVolume
                available: media.session.volumeAvailable
                onTriggered: media.showVolume=!media.showVolume
            }
            MediaButton {
                width: 36; height: 32; ink: media.ink
                visible: !media.embedded
                symbol: "collapse"; label: "Reducir reproductor"
                onTriggered: media.collapseRequested()
            }
        }
    }
}
