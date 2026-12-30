pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io

Item {
    id: service
    visible: false
    required property var preferences
    required property var theme
    property bool simulationMode: false
    readonly property string runtime: Quickshell.env("XDG_RUNTIME_DIR") || ""
    readonly property bool supported: !simulationMode && !!runtime && !!Quickshell.env("WAYLAND_DISPLAY")
    readonly property string socketPath: supported
        ? runtime+"/vshell-lock-"+Date.now()+"-"+Math.floor(Math.random()*1000000)+".sock" : ""
    readonly property bool connected: socket.connected
    property bool sleepAvailable: false
    property bool inhibited: false
    property bool locked: false
    property bool sleeping: false
    property string error: ""
    signal notice(string message)
    readonly property string configJson: JSON.stringify({
        reduceMotion: preferences.reduceMotion,
        clockTwelveHour: preferences.clockTwelveHour,
        clockSeconds: preferences.clockSeconds,
        wallpaper: preferences.backgroundUrl || Qt.resolvedUrl("../../assets/lock-landscape.png").toString(),
        text: String(theme.lockColors.text),
        wallpaperText: String(theme.wallpaperColors.text),
        onAccent: String(theme.colors.on_primary),
        scrim: String(theme.wallpaperColors.scrim),
        accent: String(theme.colors.primary),
        surface: String(theme.colors.surface),
        keyboardColors: {
            scrim: String(theme.colors.scrim),
            surface: String(theme.colors.surface),
            surface_container_high: String(theme.colors.surface_container_high),
            on_surface: String(theme.colors.on_surface),
            outline_variant: String(theme.colors.outline_variant),
            primary: String(theme.colors.primary),
            primary_container: String(theme.colors.primary_container),
            on_primary_container: String(theme.colors.on_primary_container)
        }
    })
    function send(message) {
        if (!connected) return false
        socket.write(JSON.stringify(message)+"\n")
        return true
    }
    function configure() {
        if (preferences.ready)
            send({op:"configure",auto:preferences.lockOnSleep,config:JSON.parse(configJson)})
    }
    function lockSession() {
        if (simulationMode) { notice("Bloqueo desactivado en la simulación."); return }
        if (!send({op:"lock"})) notice("El servicio de bloqueo no está disponible.")
    }
    function receive(line) {
        try {
            const event=JSON.parse(line)
            if (event.event==="availability") {
                sleepAvailable=event.available === true
                inhibited=event.inhibited === true
            } else if (event.event==="sleeping") sleeping=event.sleeping === true
            else if (event.event==="locked") locked=true
            else if (event.event==="unlocked") locked=false
            else if (event.event==="error") { error=event.message; notice(error) }
        } catch (ignored) {}
    }
    onConfigJsonChanged: configure()
    Connections {
        target: service.preferences
        function onLockOnSleepChanged() { service.configure() }
        function onReadyChanged() { service.configure() }
    }
    Process {
        id: helper
        command: [(Quickshell.env("VSHELL_EXECUTABLE") || ""),"helper","sleep-lock","--config",decodeURIComponent(Qt.resolvedUrl("../secure-lock/shell.qml").toString().replace("file://","")),"--socket",service.socketPath]
        running: false
        stderr: SplitParser { onRead: data => console.warn("V-Shell bloqueo:",data) }
        onRunningChanged: if (!running) { service.sleepAvailable=false; service.inhibited=false }
    }
    Socket {
        id: socket
        path: service.socketPath
        parser: SplitParser { onRead: data => service.receive(data) }
        onConnectedChanged: {
            if (connected) service.configure()
            else { service.sleepAvailable=false; service.inhibited=false; service.sleeping=false }
        }
    }
    Timer {
        interval: 1000; repeat: true
        running: service.supported && !service.connected
        onTriggered: {
            if (!helper.running) helper.running=true
            else socket.connected=true
        }
    }
    Component.onCompleted: if (supported) helper.running=true
}
