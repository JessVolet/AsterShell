pragma ComponentBehavior: Bound
import QtQuick
import "ElementRegistry.js" as Registry
import "CustomElements.js" as Custom

// Shared facade for widgets and menus. Each system integration lives in its adapter.
Item {
    id: data
    visible: false
    readonly property var catalog: Registry.builtins().concat(Custom.elements)
    property var libraryCovers: []
    property url libraryCollageUrl
    property var libraryArtOverrides: ({})
    property var libraryArtDefaults: ({})
    property date now: new Date()
    readonly property string timeText: Qt.formatTime(now,"HH:mm")
    readonly property string dateText: Qt.locale("es_ES").toString(now,"ddd d MMM")
    PowerService { id: power }
    AudioService { id: audio }
    PlayerService { id: media }
    readonly property bool hasBattery: power.available
    readonly property real batteryLevel: power.level
    readonly property string batteryText: power.label
    readonly property string batteryState: power.stateText
    readonly property var audioSink: audio.sink
    readonly property bool audioAvailable: audio.available
    readonly property real volume: audio.volume
    readonly property bool muted: audio.muted
    readonly property var player: media.player
    readonly property string trackTitle: media.title
    readonly property string trackArtist: media.artist
    readonly property string trackAlbum: media.album
    function setVolume(value) { audio.setVolume(value) }
    Timer { interval: 1000; repeat: true; running: true; onTriggered: data.now = new Date() }
}
