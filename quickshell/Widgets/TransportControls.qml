import QtQuick

Row {
    id: transport
    required property var ink
    required property var session
    property bool compact: false
    spacing: compact ? 4 : 8
    MediaButton {
        width: transport.compact ? 34 : 46; height: transport.compact ? 32 : 42
        ink: transport.ink; symbol: "previous"; label: "Anterior"; available: transport.session.canPrevious
        onTriggered: transport.session.command("previous")
    }
    MediaButton {
        width: transport.compact ? 42 : 88; height: transport.compact ? 32 : 42
        ink: transport.ink; prominent: true
        symbol: transport.session.playing ? "pause" : "play"
        label: transport.session.playing ? "Pausar" : "Reproducir"
        available: transport.session.canToggle
        onTriggered: transport.session.command("toggle")
    }
    MediaButton {
        width: transport.compact ? 34 : 46; height: transport.compact ? 32 : 42
        ink: transport.ink; symbol: "next"; label: "Siguiente"; available: transport.session.canNext
        onTriggered: transport.session.command("next")
    }
}
