pragma ComponentBehavior: Bound
import QtQuick
import Quickshell.Services.Mpris

// Adapter between MPRIS and the reusable player UI.
Item {
    id: session
    visible: false
    required property var services
    property bool active: false
    property int demoIndex: 0
    property bool demoPlaying: true
    property bool demoShuffle: false
    property bool demoRepeat: false
    property real demoPosition: 52
    readonly property var tracks: [
        {title:"Luz de Neón",artist:"Horizonte · Demo",length:213},
        {title:"Marea Tardía",artist:"Horizonte · Demo",length:184},
        {title:"Cielo de Cristal",artist:"Horizonte · Demo",length:246}
    ]
    readonly property var player: services.player || null
    readonly property bool simulated: !!services.simulated
    readonly property var simulatedMedia: simulated ? services.simulatedMedia : null
    readonly property bool demo: !player && !simulated
    readonly property url artUrl: demo || simulated ? Qt.resolvedUrl("../../assets/demo-cover-"+demoIndex+".png") : player.trackArtUrl || ""
    readonly property url softwareArt: demo || simulated ? Qt.resolvedUrl("../../assets/demo-scallop-"+demoIndex+".png") : ""
    readonly property url softwareCompactBlur: demo || simulated ? Qt.resolvedUrl("../../assets/demo-mini-blur-"+demoIndex+".png") : ""
    readonly property url softwareBlur: demo || simulated ? Qt.resolvedUrl("../../assets/demo-blur-"+demoIndex+".png") : ""
    readonly property string title: simulated ? (simulatedMedia ? simulatedMedia.title : "Sin reproducción") : demo ? tracks[demoIndex].title : services.trackTitle || "Sin título"
    readonly property string artist: simulated ? (simulatedMedia ? simulatedMedia.artist : "") : demo ? tracks[demoIndex].artist : services.trackArtist || "Artista desconocido"
    readonly property string sourceName: simulated ? "Simulador local" : demo ? "Demostración" : player.identity || "MPRIS"
    readonly property bool playing: simulated ? !!simulatedMedia && simulatedMedia.playing : demo ? demoPlaying : player.isPlaying
    readonly property real duration: simulated ? (simulatedMedia ? simulatedMedia.duration : 0) : demo ? tracks[demoIndex].length : player.lengthSupported ? player.length : 0
    property real position: 0
    readonly property bool seekable: simulated ? !!simulatedMedia && simulatedMedia.available : demo || (player.canSeek && player.positionSupported && duration > 0)
    readonly property bool canPrevious: simulated ? !!simulatedMedia && simulatedMedia.canPrevious : demo || player.canGoPrevious
    readonly property bool canNext: simulated ? !!simulatedMedia && simulatedMedia.canNext : demo || player.canGoNext
    readonly property bool canToggle: simulated ? !!simulatedMedia && simulatedMedia.canToggle : demo || player.canTogglePlaying
    readonly property bool shuffleAvailable: simulated ? !!simulatedMedia && simulatedMedia.available : demo || (player.canControl && player.shuffleSupported)
    readonly property bool repeatAvailable: simulated ? !!simulatedMedia && simulatedMedia.available : demo || (player.canControl && player.loopSupported)
    readonly property bool shuffled: simulated ? !!simulatedMedia && simulatedMedia.shuffle : demo ? demoShuffle : player.shuffleSupported && player.shuffle
    readonly property bool repeated: simulated ? !!simulatedMedia && simulatedMedia.repeat : demo ? demoRepeat : player.loopSupported && player.loopState === MprisLoopState.Track
    readonly property bool volumeAvailable: services.audioAvailable
    readonly property real volume: services.muted ? 0 : services.volume
    function sample() {
        position = simulated ? (simulatedMedia ? simulatedMedia.position : 0) : !player ? demoPosition : player.positionSupported ? player.position : 0
    }
    function seek(seconds) {
        if (!seekable) return
        const value=Math.max(0,Math.min(duration,seconds))
        if (simulated) { services.simulator.post("/api/media/action",{action:"seek",position:value}); return }
        if (demo) demoPosition=value
        else player.position=value
        sample()
    }
    function setVolume(value) { services.setVolume(value) }
    function command(name) {
        if (simulated) { services.simulator.post("/api/media/action",{action:name}); return }
        if (name === "shuffle" && shuffleAvailable) {
            if (demo) demoShuffle=!demoShuffle
            else player.shuffle=!player.shuffle
        } else if (name === "repeat" && repeatAvailable) {
            if (demo) demoRepeat=!demoRepeat
            else player.loopState=player.loopState === MprisLoopState.Track ? MprisLoopState.None : MprisLoopState.Track
        } else if (name === "toggle" && canToggle) {
            if (demo) demoPlaying=!demoPlaying
            else player.togglePlaying()
        } else if ((name === "next" && canNext) || (name === "previous" && canPrevious)) {
            if (demo) {
                const offset=demoShuffle && name === "next"
                    ? 1+Math.floor(Math.random()*(tracks.length-1))
                    : name === "next" ? 1 : tracks.length-1
                demoIndex=(demoIndex+offset)%tracks.length
                demoPosition=0
                sample()
            } else if (name === "next") player.next()
            else player.previous()
        }
    }
    onPlayerChanged: sample()
    onSimulatedMediaChanged: if (simulated) sample()
    onDemoPositionChanged: if (!player) sample()
    Timer {
        interval: 250; repeat: true; running: session.active && session.playing
        onTriggered: {
            if (session.demo && !session.simulated) {
                session.demoPosition += 0.25
                if (session.demoPosition >= session.duration) {
                    if (session.demoRepeat) session.demoPosition=0
                    else session.command("next")
                }
            }
            session.sample()
        }
    }
    Connections {
        target: session.player
        ignoreUnknownSignals: true
        function onPositionChanged() { session.sample() }
        function onPostTrackChanged() { session.sample() }
    }
    Component.onCompleted: { demoPosition=52; sample() }
}
