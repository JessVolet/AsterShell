import QtQuick

Item {
    id: service
    visible: false
    required property var systemData
    property bool notificationsEnabled: true
    property int durationMs: 1800
    property bool showing: false
    property real level: 0
    property bool muted: false
    property bool primed: false
    property var previousSink: null
    property real previousVolume: 0
    property bool previousMute: false

    function sample() {
        if (!systemData || !systemData.audioAvailable) {
            primed = false
            showing = false
            return
        }
        const sink = systemData.audioSink
        const volume = systemData.volume
        const silence = systemData.muted
        if (!isFinite(volume)) return
        const changed = primed && previousSink === sink &&
            (Math.abs(previousVolume-volume) > 0.0001 || previousMute !== silence)
        previousSink = sink
        previousVolume = volume
        previousMute = silence
        primed = true
        if (!notificationsEnabled || !changed) return
        level = Math.max(0, Math.min(1, volume))
        muted = silence
        showing = true
        hideTimer.restart()
    }
    onNotificationsEnabledChanged: {
        if (!notificationsEnabled) {
            showing = false
            hideTimer.stop()
        }
    }
    Connections {
        target: service.systemData
        function onVolumeChanged() { service.sample() }
        function onMutedChanged() { service.sample() }
        function onAudioAvailableChanged() { service.sample() }
        function onAudioSinkChanged() { service.sample() }
    }
    Component.onCompleted: sample()
    Timer {
        id: hideTimer
        interval: Math.max(500, service.durationMs)
        onTriggered: service.showing = false
    }
}
