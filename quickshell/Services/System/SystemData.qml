pragma ComponentBehavior: Bound
import QtQuick
import "../ElementRegistry.js" as Registry
import "../CustomElements.js" as Custom

// Shared facade for widgets and menus. Each system integration lives in its adapter.
Item {
    id: data
    visible: false
    property var software: null
    property var simulator: null
    property var preferences: null
    property var audioPulse: null
    readonly property bool simulated: !!simulator && simulator.simulationEnabled
    readonly property var simulatedState: simulated ? simulator.snapshot : null
    readonly property var simulatedBattery: simulatedState ? simulatedState.battery : null
    readonly property var simulatedAudio: simulatedState ? simulatedState.audio : null
    readonly property var simulatedMedia: simulatedState ? simulatedState.media : null
    readonly property var catalog: Registry.builtins().concat(Custom.elements)
    property var libraryCovers: []
    property url libraryCollageUrl
    property var libraryArtOverrides: ({})
    property var libraryArtDefaults: ({})
    property date now: new Date()
    readonly property string timeText: Qt.formatTime(now, preferences && preferences.clockTwelveHour
        ? (preferences.clockSeconds ? "h:mm:ss AP" : "h:mm AP")
        : (preferences && preferences.clockSeconds ? "HH:mm:ss" : "HH:mm"))
    readonly property string dateText: Qt.locale("es_ES").toString(now,"ddd d MMM")
    PowerService { id: power }
    AudioService { id: audio }
    PlayerService { id: media }
    readonly property bool hasBattery: simulated ? !!simulatedBattery && simulatedBattery.available : power.available
    readonly property real batteryLevel: simulated ? (hasBattery ? simulatedBattery.level : -1) : power.level
    readonly property string batteryText: simulated ? (hasBattery ? Math.round(batteryLevel*100)+"% de carga" : "Sin batería detectada") : power.label
    readonly property string batteryState: simulated ? (simulatedBattery ? simulatedBattery.stateText || "Estado pendiente" : "Sin batería") : power.stateText
    readonly property var audioSink: simulated ? null : audio.sink
    readonly property bool audioAvailable: simulated ? !!simulatedAudio && simulatedAudio.available : audio.available
    readonly property real volume: simulated ? (simulatedAudio ? simulatedAudio.volume : 0) : audio.volume
    readonly property bool muted: simulated ? !!simulatedAudio && simulatedAudio.muted : audio.muted
    readonly property var player: simulated ? null : media.player
    readonly property string trackTitle: simulated ? (simulatedMedia ? simulatedMedia.title : "") : media.title
    readonly property string trackArtist: simulated ? (simulatedMedia ? simulatedMedia.artist : "") : media.artist
    readonly property string trackAlbum: simulated ? (simulatedMedia ? simulatedMedia.album : "") : media.album
    function setVolume(value) {
        if (simulated) simulator.post("/api/audio",{volume:Math.max(0,Math.min(1,value)),muted:false})
        else audio.setVolume(value)
    }
    function setMuted(value) {
        if (simulated) simulator.post("/api/audio",{muted:value})
        else if (audio.sink && audio.sink.audio) audio.sink.audio.muted=value
    }
    Timer { interval: 1000; repeat: true; running: true; onTriggered: data.now = new Date() }
}
