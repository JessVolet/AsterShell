import QtQuick
import Quickshell.Services.Pipewire

Item {
    id: audio
    visible: false
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property bool available: !!sink && !!sink.audio
    readonly property real volume: available ? sink.audio.volume : 0
    readonly property bool muted: available && sink.audio.muted
    function setVolume(value) {
        if (!available || !isFinite(value)) return
        sink.audio.volume = Math.max(0,Math.min(1,value))
        if (value > 0 && muted) sink.audio.muted = false
    }
    PwObjectTracker { objects: audio.sink ? [audio.sink] : [] }
}
