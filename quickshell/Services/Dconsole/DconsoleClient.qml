pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io

// One versioned NDJSON connection shared by the library and game overlay.
Item {
    id: client
    visible: false
    property string socketPath: Quickshell.env("ASTER_DCONSOLE_SOCKET") ||
        (Quickshell.env("XDG_RUNTIME_DIR") ? Quickshell.env("XDG_RUNTIME_DIR") + "/dconsole.sock" :
         Quickshell.env("UID") ? "/tmp/dconsole-" + Quickshell.env("UID") + ".sock" : "")
    readonly property bool connected: socket.connected
    readonly property bool isolated: Quickshell.env("ASTER_ISOLATED_NIRI") === "1"
    property bool overlayAcknowledged: false
    property string overlayRequest: ""
    property var pending: ({})
    property int sequence: 0
    property var games: []
    property var catalog: []
    property var catalogRequest: null
    property var catalogBuffer: []
    property string catalogError: ""
    function refreshCatalog() {
        if (!connected || catalogRequest) return
        catalogBuffer = []
        catalogError = ""
        catalogRequest = request("library.list", {limit:100, offset:0, installed_only:false})
    }
    property var recentSessions: []
    property string recentError: ""
    property var session: null
    property var activeGame: null
    property string latestListRequest: ""
    property string libraryError: ""
    property string feedback: ""
    signal eventReceived(string topic, var payload)
    signal completed(string action, var data, string error)
    signal responseReceived(string id, string action, var data, string error)
    function setOverlayActive(active) {
        // A nested compositor shares physical devices with the host.
        if (!isolated || Quickshell.env("ASTER_NIRI_GRAB_GAMEPAD") === "1")
            overlayRequest = request("overlay.active", {active:active})
    }
    property var pendingLaunchGame: null
    property bool workspaceRouting: !!Quickshell.env("NIRI_SOCKET")
    function restoreHomeWorkspace() {
        if (workspaceRouting && !workspaceReturn.running && Quickshell.env("VSHELL_EXECUTABLE"))
            workspaceReturn.running = true
    }
    function launchGame(game) {
        if (!game || !connected) return "Dconsole no está conectado."
        if (isolated && (!game.launch_uri || String(game.launch_uri).includes("://")))
            return "Este lanzamiento por URI puede abrir el juego en la sesión anfitriona."
        if (pendingLaunchGame || (session && workspaceRouting)) return "Ya hay un juego activo o iniciándose."
        if (workspaceRouting) {
            pendingLaunchGame = game.id
            workspaceFocus.running = true
        } else request("library.launch", {game_id:game.id})
        return ""
    }
    onConnectedChanged: {
        if (connected) Qt.callLater(function() {
            if (client.connected) { client.request("session.active"); client.refreshCatalog() }
        })
        else {
            pending = ({})
            overlayAcknowledged = false
            overlayRequest = ""
            session = null
            activeGame = null
            games = []
            catalog = []
            catalogRequest = null
            recentSessions = []
            libraryError = "Dconsole no está conectado."
        }
    }

    function request(action, fields) {
        if (!connected) return ""
        const id = "aster-" + (++sequence)
        const message = Object.assign({}, fields || {}, {v:1, id:id, type:"command", action:action})
        const next = Object.assign({}, pending)
        const slow = ["library.sync", "library.enrich_artwork", "ra.match_roms"].indexOf(action) >= 0
        next[id] = {action:action, overlayActive:fields ? fields.active : false,
                    deadline:Date.now()+(action === "hooks.run" ? 610000 : slow ? 180000 : 15000)}
        pending = next
        socket.write(JSON.stringify(message) + "\n")
        return id
    }
    function refreshLibrary(query, offset) {
        if (!connected) { libraryError = "Dconsole no está conectado."; return }
        libraryError = ""
        latestListRequest = request("library.list", {query:query || "", limit:100, offset:offset || 0, installed_only:true})
    }
    function receive(line) {
        let msg
        try { msg = JSON.parse(line) } catch (e) { return }
        if (msg.v !== 1) return
        if (msg.type === "event") {
            eventReceived(msg.topic || "", msg.data)
            if ((msg.topic || "").startsWith("session.")) request("session.active")
            return
        }
        if (msg.type !== "response" || !pending[msg.id]) return
        const action = pending[msg.id].action
        const overlayActive = pending[msg.id].overlayActive
        const next = Object.assign({}, pending)
        delete next[msg.id]
        pending = next
        const error = msg.ok ? "" : (msg.error || "Error de Dconsole")
        if (action === "overlay.active" && msg.id === overlayRequest) {
            overlayAcknowledged = !error && !!overlayActive
            overlayRequest = ""
        }
        if (action === "library.list" && msg.id === catalogRequest) {
            if (error) { catalogError = error; catalogRequest = null }
            else {
                const page = msg.data && msg.data.games ? msg.data.games : []
                catalogBuffer = catalogBuffer.concat(page)
                // Show available covers while subsequent pages are loading.
                catalog = catalogBuffer
                if (page.length === 100)
                    catalogRequest = request("library.list", {limit:100, offset:catalogBuffer.length, installed_only:false})
                else { catalog = catalogBuffer; catalogRequest = null }
            }
        }
        if (action === "library.list" && msg.id === latestListRequest) {
            libraryError = error
            if (!error) games = msg.data && msg.data.games ? msg.data.games : []
        }
        if (action === "session.recent") {
            recentError = error
            if (!error) recentSessions = msg.data && msg.data.sessions ? msg.data.sessions : []
        }
        if (action === "session.active" && !error) {
            const previousSession = session
            session = msg.data && msg.data.active ? msg.data.session : null
            if (previousSession && !session) restoreHomeWorkspace()
            if (!session) activeGame = null
            else if (!activeGame || activeGame.id !== session.game_id)
                request("library.detail", {game_id:session.game_id})
        }
        if (action === "library.detail" && !error && msg.data && msg.data.game &&
                session && msg.data.game.id === session.game_id)
            activeGame = msg.data.game
        if (action === "library.launch" && error) restoreHomeWorkspace()
        if (error) feedback = error
        responseReceived(msg.id, action, msg.data, error)
        completed(action, msg.data, error)
    }
    function expire() {
        const next = Object.assign({}, pending)
        let changed = false
        for (const id in next) {
            if (next[id].deadline > Date.now()) continue
            const action = next[id].action
            delete next[id]; changed = true
            if (action === "library.list") libraryError = "Dconsole tardó demasiado en responder."
            if (id === overlayRequest) { overlayAcknowledged = false; overlayRequest = "" }
            if (id === catalogRequest) { catalogRequest = null; catalogError = "Dconsole tardó demasiado en responder." }
            responseReceived(id, action, null, "Tiempo de espera agotado")
            completed(action, null, "Tiempo de espera agotado")
        }
        if (changed) pending = next
    }
    function probeSocket() {
        if (socketPath && !connected && !probe.running) probe.running = true
    }
    Component.onCompleted: probeSocket()
    Process {
        id: workspaceFocus
        command: ["niri", "msg", "action", "focus-workspace", "juegos"]
        onExited: function(code) {
            const gameId = client.pendingLaunchGame
            client.pendingLaunchGame = null
            if (gameId === null) return
            if (code === 0 && client.connected) client.request("library.launch", {game_id:gameId})
            else {
                const error = "No se pudo abrir el espacio Juegos. Revisa la configuración de Niri."
                client.feedback = error
                client.responseReceived("", "library.launch", null, error)
            }
        }
    }
    Process {
        id: workspaceReturn
        command: [Quickshell.env("VSHELL_EXECUTABLE") || "", "helper", "workspace", "focus-if", "juegos", "inicio"]
    }
    Process {
        id: probe
        command: ["test", "-S", client.socketPath]
        // The exit status enum is not exported to QML by every Qt build.
        // qmllint disable signal-handler-parameters
        onExited: function(exitCode) {
            if (exitCode === 0 && !client.connected) socket.connected = true
        }
        // qmllint enable signal-handler-parameters
    }
    Socket {
        id: socket
        path: client.socketPath
        parser: SplitParser { onRead: data => client.receive(data) }
    }
    Timer {
        interval: 10000; repeat: true; running: !client.connected && client.socketPath !== ""
        onTriggered: client.probeSocket()
    }
    Timer { interval: 1000; repeat: true; running: true; onTriggered: client.expire() }
}
