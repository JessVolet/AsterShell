pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import "../../Services/System"
import Quickshell.Io

Item {
    id: page
    required property var theme
    property var simulator: null
    property bool reduceMotion: !!theme && theme.reduceMotion === true
    readonly property bool simulated: !!simulator && simulator.simulationEnabled
    readonly property bool isolatedSession: Quickshell.env("ASTER_ISOLATED_NIRI") === "1"
    readonly property bool hostWritesAllowed: simulated || !isolatedSession
    property bool showBack: true
    signal backRequested()
    signal textEntryRequested(var field, string value, bool secret)

    property var networks: []
    property string scanError: ""
    property string connectionError: ""
    property var ethernetDevices: []
    property var vpnProfiles: []
    property string connectingSsid: ""
    property string actionKind: ""
    property string actionId: ""
    property string actionLabel: ""
    property string actionFailureKind: ""
    property string pendingActionSecret: ""
    property string lastVpnUuid: ""
    property string lastVpnName: ""
    property bool vpnSecretTried: false

    readonly property bool working: network.busy || scanner.running || connector.running ||
        networkAction.running || ethernetProbe.running || vpnProbe.running || vpnActiveProbe.running
    readonly property bool scanning: scanner.running
    readonly property bool wifiEnabled: network.wifiState === "enabled"
    readonly property bool wifiKnown: network.wifiState !== "unknown"

    function syncSimulatedNetworks() {
        const data = simulator ? simulator.snapshot : null
        networks = wifiEnabled && data && data.network ? data.network.networks : []
    }

    function splitFields(line) {
        let fields = [], field = "", escape = false
        for (let i = 0; i < line.length; ++i) {
            const c = line[i]
            if (escape) { field += c; escape = false }
            else if (c === "\\") escape = true
            else if (c === ":") { fields.push(field); field = "" }
            else field += c
        }
        fields.push(field)
        return fields
    }

    function wifiSummary() {
        if (network.errorText) return "No se pudo cambiar el estado de Wi-Fi."
        if (!wifiKnown) return "No disponible"
        return wifiEnabled ? "Activado" : "Apagado"
    }

    function wifiStatusMessage() {
        if (network.errorText) return "No se pudo cambiar el estado de Wi-Fi."
        if (connectionError) return connectionError
        if (scanError) return scanError
        if (!wifiKnown) return "El servicio de Wi-Fi no está disponible."
        if (!wifiEnabled) return "Activa Wi-Fi para ver las redes."
        if (networks.length === 0)
            return scanner.running ? "Buscando redes…" : "No se encontraron redes."
        return ""
    }

    function classifyNmFailure(raw) {
        const text = String(raw || "").toLowerCase()
        if (!text) return ""
        if (text.includes("secrets were required") || text.includes("no secrets") ||
            text.includes("password") || text.includes("secret") ||
            text.includes("contraseña") || text.includes("secreto"))
            return "secrets"
        if (text.includes("not authorized") || text.includes("insufficient privileges") ||
            text.includes("permission") || text.includes("no autorizado") ||
            text.includes("permisos"))
            return "permission"
        if (text.includes("unknown connection") || text.includes("unknown device") ||
            text.includes("not found") || text.includes("no encontrado"))
            return "not-found"
        if (text.includes("timed out") || text.includes("timeout") ||
            text.includes("tiempo de espera"))
            return "timeout"
        if (text.includes("authentication") || text.includes("802-1x") ||
            text.includes("wrong password") || text.includes("invalid") ||
            text.includes("autenticación"))
            return "auth"
        if (text.includes("unavailable") || text.includes("not ready") ||
            text.includes("no disponible"))
            return "unavailable"
        if (text.includes("command not found") || text.includes("no such file"))
            return "missing"
        return "failed"
    }

    function networkErrorMessage(reason, kind) {
        if (reason === "permission")
            return "NetworkManager rechazó la operación por permisos."
        if (reason === "not-found")
            return "No se encontró el dispositivo o perfil de conexión."
        if (reason === "timeout")
            return "NetworkManager agotó el tiempo de espera."
        if (reason === "missing")
            return "No se encontró nmcli o NetworkManager no está disponible."
        if (reason === "unavailable")
            return "La interfaz de red no está disponible en este momento."
        if (reason === "secrets" || reason === "auth") {
            if (kind === "wifi-connect")
                return "No se pudo autenticar en la red. Revisa la contraseña y la configuración."
            if (kind === "vpn-up")
                return "No se pudo activar la VPN. Revisa sus credenciales y el perfil."
            return "La operación requiere credenciales válidas."
        }
        if (kind === "wifi-connect")
            return "No se pudo conectar. Revisa la contraseña y la configuración de la red."
        if (kind === "ethernet-up")
            return "No se pudo activar la conexión Ethernet."
        if (kind === "ethernet-down")
            return "No se pudo desconectar la conexión Ethernet."
        if (kind === "vpn-up")
            return "No se pudo activar el perfil VPN."
        if (kind === "vpn-down")
            return "No se pudo desactivar el perfil VPN."
        return "No se pudo completar la operación de red."
    }

    function refresh() {
        network.refresh()
        if (simulated) return
        if (wifiEnabled && !scanner.running && !connector.running) scanner.running = true
        if (!ethernetProbe.running) ethernetProbe.running = true
        if (!vpnProbe.running && !vpnActiveProbe.running) vpnProbe.running = true
    }

    property string selectedSsid: ""
    property bool passwordPrompt: false
    property string promptKind: "wifi"
    property string selectedVpnUuid: ""
    property string selectedVpnName: ""
    property string promptError: ""
    readonly property var promptScope: promptOverlay
    // Held only until the child process starts. Never included in command arguments.
    property string pendingPassword: ""
    property string connectorErrorDetail: ""

    function connectTo(entry) {
        if (working || !wifiEnabled || !entry || !entry.ssid) return
        if (!hostWritesAllowed) {
            connectionError = "Los cambios de red están deshabilitados en la sesión aislada."
            return
        }
        if (entry.security && entry.security !== "--") {
            if (entry.security.indexOf("802.1X") >= 0) {
                connectionError = "Esta red requiere configuración empresarial en NetworkManager."
                return
            }
            promptKind = "wifi"
            selectedSsid = entry.ssid
            promptError = ""
            passwordPrompt = true
        } else startConnection(entry.ssid, "")
    }

    function cancelPassword() {
        if (passwordInput) passwordInput.text = ""
        pendingPassword = ""
        pendingActionSecret = ""
        passwordPrompt = false
        promptError = ""
        promptKind = "wifi"
        selectedSsid = ""
        selectedVpnUuid = ""
        selectedVpnName = ""
    }

    function submitPassword() {
        if (connector.running || networkAction.running || network.busy || !passwordPrompt) return
        const value = passwordInput ? passwordInput.text : ""
        if (promptKind === "vpn") {
            if (!selectedVpnUuid) { cancelPassword(); return }
            if (!value.length) {
                promptError = "Introduce la contraseña o secreto del perfil VPN."
                return
            }
            const uuid = selectedVpnUuid
            const name = selectedVpnName
            if (passwordInput) passwordInput.text = ""
            passwordPrompt = false
            promptError = ""
            selectedVpnUuid = ""
            selectedVpnName = ""
            startVpnWithSecret(uuid, name, value)
            return
        }
        if (!wifiEnabled || !selectedSsid) return
        const ssid = selectedSsid
        if (passwordInput) passwordInput.text = ""
        passwordPrompt = false
        selectedSsid = ""
        startConnection(ssid, value)
    }

    function startConnection(ssid, password) {
        connectionError = ""
        scanError = ""
        if (!hostWritesAllowed) {
            connectionError = "Los cambios de red están deshabilitados en la sesión aislada."
            return
        }
        if (simulated) {
            const entry = networks.find(function(n) { return n.ssid === ssid })
            simulator.post("/api/network", {
                connected: true,
                ssid: ssid,
                security: entry ? entry.security : "--",
                signal: entry ? entry.signal : 0
            })
            pendingPassword = ""
            return
        }
        connectorErrorDetail = ""
        connectingSsid = ssid
        pendingPassword = password
        connector.command = password
            ? ["nmcli", "--ask", "--wait", "20", "device", "wifi", "connect", ssid]
            : ["nmcli", "--wait", "20", "device", "wifi", "connect", ssid]
        connector.stdinEnabled = !!password
        connector.running = true
    }

    function ethernetDescription(device) {
        const state = String(device.state || "")
        if (state === "connected")
            return "Conectada" + (device.connection ? " · " + device.connection : "")
        if (state === "connecting") return "Conectando…"
        if (state === "deactivating") return "Desconectando…"
        if (state === "disconnected") return "Desconectada"
        if (state === "unavailable") return "Sin cable o interfaz no disponible"
        if (state === "unmanaged") return "No gestionada por NetworkManager"
        return state || "Estado desconocido"
    }

    function ethernetActionHint(device) {
        if (isActionRunning("ethernet-up", device.device) ||
            isActionRunning("ethernet-down", device.device))
            return device.connected ? "Desconectando…" : "Conectando…"
        return device.connected ? "Desconectar" : "Conectar"
    }

    function vpnDescription(profile) {
        const type = profile.type === "wireguard" ? "WireGuard" : "VPN"
        return (profile.active ? "Activa" : "Inactiva") + " · " + type
    }

    function vpnActionHint(profile) {
        if (isActionRunning("vpn-up", profile.uuid) ||
            isActionRunning("vpn-down", profile.uuid))
            return profile.active ? "Desconectando…" : "Conectando…"
        return profile.active ? "Desconectar" : "Conectar"
    }

    function isActionRunning(kind, id) {
        return networkAction.running && actionKind === kind && actionId === id
    }

    function runAction(kind, id, label, args) {
        actionKind = kind
        actionId = id
        actionLabel = label
        actionFailureKind = ""
        networkAction.command = args
        networkAction.stdinEnabled = !!pendingActionSecret
        networkAction.running = true
    }

    function toggleEthernet(device) {
        if (!hostWritesAllowed || working || !device || !device.device || !device.canToggle) return
        connectionError = ""
        scanError = ""
        const kind = device.connected ? "ethernet-down" : "ethernet-up"
        const verb = device.connected ? "disconnect" : "connect"
        pendingActionSecret = ""
        runAction(kind, device.device, device.device, [
            "nmcli", "--wait", "30", "device", verb, device.device
        ])
    }

    function activateVpn(profile) {
        if (!hostWritesAllowed || working || !profile || !profile.uuid) return
        connectionError = ""
        scanError = ""
        vpnSecretTried = false
        lastVpnUuid = profile.uuid
        lastVpnName = profile.name || profile.uuid
        pendingActionSecret = ""
        if (profile.active)
            runAction("vpn-down", profile.uuid, lastVpnName, [
                "nmcli", "--wait", "30", "connection", "down", profile.uuid
            ])
        else
            runAction("vpn-up", profile.uuid, lastVpnName, [
                "nmcli", "--wait", "30", "connection", "up", profile.uuid
            ])
    }

    function startVpnWithSecret(uuid, name, secret) {
        if (!hostWritesAllowed) {
            connectionError = "Los cambios de red están deshabilitados en la sesión aislada."
            return
        }
        connectionError = ""
        scanError = ""
        vpnSecretTried = true
        lastVpnUuid = uuid
        lastVpnName = name || uuid
        pendingActionSecret = secret
        runAction("vpn-up", uuid, lastVpnName, [
            "nmcli", "--ask", "--wait", "30", "connection", "up", uuid
        ])
    }

    onVisibleChanged: {
        if (visible) Qt.callLater(page.refresh)
        else if (passwordPrompt) cancelPassword()
    }
    Component.onCompleted: if (visible) Qt.callLater(page.refresh)

    NetworkControl {
        id: network
        simulator: page.simulator
        active: page.visible
        onWifiStateChanged: {
            if (page.simulated) page.syncSimulatedNetworks()
            else if (page.wifiEnabled && page.visible && !connector.running && !scanner.running)
                scanner.running = true
            else if (!page.wifiEnabled) page.networks = []
        }
    }
    Connections {
        target: page.simulated ? page.simulator : null
        function onSnapshotChanged() { page.syncSimulatedNetworks() }
    }
    Process {
        id: scanner
        command: ["nmcli", "-t", "-f", "IN-USE,SIGNAL,SECURITY,SSID", "device", "wifi", "list", "--rescan", "auto"]
        stdout: StdioCollector {
            onStreamFinished: {
                const rows = []
                const lines = text.split("\n")
                for (const line of lines) {
                    if (!line) continue
                    const f = page.splitFields(line)
                    if (f.length < 4 || !f[3]) continue
                    const entry = {active:f[0] === "*", signal: Number(f[1]) || 0, security:f[2], ssid:f[3]}
                    const index = rows.findIndex(r => r.ssid === entry.ssid && r.security === entry.security)
                    if (index < 0) rows.push(entry)
                    else if (entry.active || (!rows[index].active && entry.signal > rows[index].signal)) rows[index] = entry
                }
                rows.sort((a,b) => Number(b.active) - Number(a.active) || b.signal - a.signal)
                if (page.wifiEnabled) page.networks = rows
            }
        }
        stderr: StdioCollector {}
        // qmllint disable signal-handler-parameters
        onExited: function(exitCode) {
            if (exitCode !== 0 && page.wifiEnabled && !page.scanError)
                page.scanError = "No se pudieron leer las redes Wi-Fi."
        }
        // qmllint enable signal-handler-parameters
        onRunningChanged: if (running) page.scanError = ""
    }
    Process {
        id: connector
        onStarted: {
            if (page.pendingPassword) {
                write(page.pendingPassword + "\n")
                page.pendingPassword = ""
            }
        }
        stderr: StdioCollector {
            waitForEnd: false
            onDataChanged: page.connectorErrorDetail = page.classifyNmFailure(text)
        }
        // Do not display process output, which may contain sensitive input.
        // qmllint disable signal-handler-parameters
        onExited: function(exitCode) {
            page.pendingPassword = ""
            const failure = page.connectorErrorDetail
            page.connectorErrorDetail = ""
            if (exitCode !== 0) {
                page.connectionError = page.networkErrorMessage(failure, "wifi-connect")
            }
        }
        // qmllint enable signal-handler-parameters
        onRunningChanged: {
            if (!running) {
                page.pendingPassword = ""
                page.connectingSsid = ""
                if (page.visible) Qt.callLater(page.refresh)
            }
        }
    }
    Process {
        id: ethernetProbe
        command: ["nmcli", "-t", "-f", "DEVICE,TYPE,STATE,CONNECTION", "device", "status"]
        stdout: StdioCollector {
            onStreamFinished: {
                const rows = []
                const lines = text.split("\n")
                for (let i = 0; i < lines.length; ++i) {
                    const line = lines[i]
                    if (!line) continue
                    const f = page.splitFields(line)
                    if (f.length < 3 || f[1] !== "ethernet" || !f[0]) continue
                    const state = f[2]
                    rows.push({
                        device: f[0],
                        state: state,
                        connection: f.length > 3 ? f[3] : "",
                        connected: state === "connected",
                        canToggle: state === "connected" || state === "disconnected"
                    })
                }
                page.ethernetDevices = rows
            }
        }
        stderr: StdioCollector {}
        // qmllint disable signal-handler-parameters
        onExited: function(exitCode) {
            if (exitCode !== 0) page.ethernetDevices = []
        }
        // qmllint enable signal-handler-parameters
    }
    Process {
        id: vpnProbe
        command: ["nmcli", "-t", "-f", "UUID,NAME,TYPE", "connection", "show"]
        stdout: StdioCollector {
            onStreamFinished: {
                const rows = []
                const lines = text.split("\n")
                for (let i = 0; i < lines.length; ++i) {
                    const line = lines[i]
                    if (!line) continue
                    const f = page.splitFields(line)
                    if (f.length < 3 || !f[0] || !f[1]) continue
                    const type = f[2].toLowerCase()
                    if (type !== "vpn" && type !== "wireguard") continue
                    rows.push({uuid: f[0], name: f[1], type: type, active: false})
                }
                rows.sort(function(a, b) { return a.name.localeCompare(b.name) })
                page.vpnProfiles = rows
            }
        }
        stderr: StdioCollector {}
        // qmllint disable signal-handler-parameters
        onExited: function(exitCode) {
            if (exitCode === 0 && page.vpnProfiles.length > 0 && !vpnActiveProbe.running)
                vpnActiveProbe.running = true
            else if (exitCode !== 0)
                page.vpnProfiles = []
        }
        // qmllint enable signal-handler-parameters
    }
    Process {
        id: vpnActiveProbe
        command: ["nmcli", "-t", "-f", "UUID", "connection", "show", "--active"]
        stdout: StdioCollector {
            onStreamFinished: {
                const active = {}
                const lines = text.split("\n")
                for (let i = 0; i < lines.length; ++i) {
                    if (!lines[i]) continue
                    const f = page.splitFields(lines[i])
                    if (f[0]) active[f[0]] = true
                }
                page.vpnProfiles = page.vpnProfiles.map(function(profile) {
                    const updated = Object.assign({}, profile)
                    updated.active = !!active[profile.uuid]
                    return updated
                })
            }
        }
        stderr: StdioCollector {}
    }
    Process {
        id: networkAction
        onStarted: {
            if (page.pendingActionSecret) {
                write(page.pendingActionSecret + "\n")
                page.pendingActionSecret = ""
            }
        }
        // Never expose raw process output; it can contain connection details.
        stderr: StdioCollector {
            waitForEnd: false
            onDataChanged: page.actionFailureKind = page.classifyNmFailure(text)
        }
        // qmllint disable signal-handler-parameters
        onExited: function(exitCode) {
            const kind = page.actionKind
            const failure = page.actionFailureKind
            const wasVpnSecret = page.vpnSecretTried
            const vpnUuid = page.lastVpnUuid
            const vpnName = page.lastVpnName
            page.actionKind = ""
            page.actionId = ""
            page.actionLabel = ""
            page.actionFailureKind = ""
            page.pendingActionSecret = ""
            if (exitCode !== 0) {
                if (kind === "vpn-up" && failure === "secrets" && !wasVpnSecret && vpnUuid) {
                    page.connectionError = ""
                    page.promptKind = "vpn"
                    page.selectedVpnUuid = vpnUuid
                    page.selectedVpnName = vpnName
                    page.promptError = ""
                    page.passwordPrompt = true
                } else {
                    page.connectionError = page.networkErrorMessage(failure, kind)
                }
            } else if (kind === "vpn-up") {
                page.vpnSecretTried = false
            }
        }
        // qmllint enable signal-handler-parameters
        onRunningChanged: {
            if (!running) {
                page.pendingActionSecret = ""
                if (page.visible) Qt.callLater(page.refresh)
            }
        }
    }

    SettingsFlickable {
        id: scroll
        anchors.fill: parent
        reduceMotion: page.reduceMotion
        contentWidth: width
        contentHeight: body.implicitHeight + 24
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        Column {
            id: body
            width: scroll.width
            spacing: 12

            Row {
                width: parent.width
                spacing: 12

                Rectangle {
                    visible: page.showBack
                    width: visible ? 44 : 0
                    height: 44
                    radius: 22
                    color: page.theme.colors.surface_container_high
                    border.width: activeFocus ? 2 : 0
                    border.color: page.theme.colors.primary
                    readonly property bool gamepadFocusable: visible
                    function gamepadActivate() { page.backRequested() }
                    activeFocusOnTab: visible
                    Accessible.role: Accessible.Button
                    Accessible.name: "Volver"
                    Accessible.onPressAction: gamepadActivate()

                    Text {
                        anchors.centerIn: parent
                        text: "‹"
                        color: page.theme.colors.on_surface
                        font.pixelSize: 32
                    }
                    MouseArea {
                        anchors.fill: parent
                        enabled: page.showBack
                        onClicked: page.backRequested()
                    }
                    Keys.onPressed: function(event) {
                        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
                            page.backRequested()
                            event.accepted = true
                        }
                    }
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.max(1, parent.width - (page.showBack ? 56 : 0))
                    text: "Conexiones"
                    color: page.theme.colors.on_surface
                    font.pixelSize: 30
                    font.weight: Font.Bold
                    elide: Text.ElideRight
                }
            }

            Text {
                width: parent.width
                text: "Redes Wi-Fi, Ethernet y VPN mediante NetworkManager."
                color: page.theme.colors.on_surface_variant
                font.pixelSize: 15
                wrapMode: Text.WordWrap
            }

            SettingAction {
                theme: page.theme
                label: "Wi-Fi"
                description: page.wifiSummary()
                checked: page.wifiEnabled
                trailing: !page.wifiKnown ? "—" : (page.wifiEnabled ? "Sí" : "No")
                enabled: page.hostWritesAllowed && page.wifiKnown && !page.working
                onTriggered: {
                    page.connectionError = ""
                    page.scanError = ""
                    network.setWifi(!page.wifiEnabled)
                }
            }

            Row {
                width: parent.width
                spacing: 10

                SettingAction {
                    width: parent.width
                    theme: page.theme
                    label: page.scanning ? "Buscando…" : "Actualizar redes"
                    description: "Reexplora Wi-Fi, Ethernet y VPN. Las contraseñas no se muestran ni se guardan en la shell."
                    trailing: page.scanning ? "…" : "↻"
                    enabled: !page.working
                    onTriggered: page.refresh()
                }
            }

            Text {
                id: statusText
                width: parent.width
                visible: text.length > 0
                text: page.wifiStatusMessage()
                color: page.theme.colors.on_surface_variant
                font.pixelSize: 15
                wrapMode: Text.WordWrap
            }

            Text {
                width: parent.width
                topPadding: 4
                text: "Redes disponibles"
                color: page.theme.colors.on_surface
                font.pixelSize: 20
                font.weight: Font.DemiBold
                elide: Text.ElideRight
            }

            Repeater {
                model: page.wifiEnabled ? page.networks : []
                delegate: Rectangle {
                    id: networkRow
                    required property var modelData
                    width: body.width
                    height: 64
                    radius: 18
                    readonly property bool canConnect: !modelData.active && page.wifiEnabled &&
                        page.hostWritesAllowed && !page.working
                    readonly property bool gamepadFocusable: canConnect
                    function gamepadActivate() { if (canConnect) page.connectTo(modelData) }
                    activeFocusOnTab: canConnect
                    Accessible.role: Accessible.Button
                    Accessible.name: modelData.ssid
                    Accessible.onPressAction: gamepadActivate()
                    color: modelData.active ? page.theme.colors.primary_container : page.theme.colors.surface_container_high
                    border.width: activeFocus ? 2 : 0
                    border.color: page.theme.colors.primary
                    Text {
                        x: 16; y: 8; width: parent.width-32; elide: Text.ElideRight
                        text: networkRow.modelData.ssid
                        font.pixelSize: 18; font.weight: Font.DemiBold
                        color: networkRow.modelData.active ? page.theme.colors.on_primary_container : page.theme.colors.on_surface
                    }
                    Text {
                        x: 16; y: 35; width: parent.width-132; elide: Text.ElideRight
                        text: (networkRow.modelData.active ? "Conectada · " : "") +
                            networkRow.modelData.signal + "% · " +
                            (networkRow.modelData.security || "Abierta")
                        font.pixelSize: 14
                        color: networkRow.modelData.active ? page.theme.colors.on_primary_container : page.theme.colors.on_surface_variant
                    }
                    Text {
                        anchors.right: parent.right; anchors.rightMargin: 16; anchors.verticalCenter: parent.verticalCenter
                        visible: connector.running && page.connectingSsid === networkRow.modelData.ssid
                        text: "Conectando…"
                        font.pixelSize: 14
                        color: networkRow.modelData.active ? page.theme.colors.on_primary_container : page.theme.colors.on_surface_variant
                    }
                    MouseArea {
                        anchors.fill: parent
                        enabled: networkRow.canConnect
                        onClicked: networkRow.gamepadActivate()
                    }
                    Keys.onPressed: function(event) {
                        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
                            networkRow.gamepadActivate()
                            event.accepted = true
                        }
                    }
                }
            }

            Text {
                width: parent.width
                topPadding: 4
                visible: page.ethernetDevices.length > 0
                text: "Ethernet"
                color: page.theme.colors.on_surface
                font.pixelSize: 20
                font.weight: Font.DemiBold
                elide: Text.ElideRight
            }

            Repeater {
                model: page.ethernetDevices
                delegate: SettingAction {
                    id: ethernetRow
                    required property var modelData
                    width: body.width
                    theme: page.theme
                    label: "Ethernet · " + modelData.device
                    description: page.ethernetDescription(modelData)
                    trailing: page.ethernetActionHint(modelData)
                    enabled: page.hostWritesAllowed && !page.working && modelData.canToggle
                    onTriggered: page.toggleEthernet(modelData)
                }
            }

            Text {
                width: parent.width
                topPadding: 4
                visible: page.vpnProfiles.length > 0
                text: "VPN"
                color: page.theme.colors.on_surface
                font.pixelSize: 20
                font.weight: Font.DemiBold
                elide: Text.ElideRight
            }

            Repeater {
                model: page.vpnProfiles
                delegate: SettingAction {
                    id: vpnRow
                    required property var modelData
                    width: body.width
                    theme: page.theme
                    label: modelData.name
                    description: page.vpnDescription(modelData)
                    trailing: page.vpnActionHint(modelData)
                    enabled: page.hostWritesAllowed && !page.working
                    onTriggered: page.activateVpn(modelData)
                }
            }

            Rectangle {
                width: parent.width
                height: 1
                color: page.theme.colors.outline_variant
            }

            Rectangle {
                width: parent.width
                implicitHeight: providerInfo.implicitHeight + 24
                radius: 16
                color: page.theme.colors.surface_container

                Column {
                    id: providerInfo
                    x: 16
                    y: 12
                    width: Math.max(1, parent.width - 32)
                    spacing: 4

                    Text {
                        width: parent.width
                        text: "Proveedor y límites"
                        color: page.theme.colors.on_surface
                        font.pixelSize: 16
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                    }
                    Text {
                        width: parent.width
                        text: "Proveedor: NetworkManager mediante nmcli. Ethernet y VPN se muestran solo cuando se detectan interfaces o perfiles reales. Las contraseñas se solicitan en esta página, se ocultan y se envían por entrada estándar, nunca como argumentos ni en registros."
                        color: page.theme.colors.on_surface_variant
                        font.pixelSize: 13
                        wrapMode: Text.WordWrap
                    }
                }
            }
        }
    }

    Rectangle {
        id: promptOverlay
        anchors.fill: parent
        visible: page.passwordPrompt
        z: 10
        color: Qt.alpha(page.theme.colors.scrim, 0.65)
        MouseArea { anchors.fill: parent }
        Rectangle {
            anchors.centerIn: parent
            width: Math.min(parent.width - 48, 460)
            implicitHeight: promptColumn.implicitHeight + 40
            radius: 24
            color: page.theme.colors.surface_container_high
            Column {
                id: promptColumn
                x: 20; y: 20
                width: parent.width - 40
                spacing: 10
                Text {
                    width: parent.width
                    text: page.promptKind === "vpn"
                        ? "Conectar a " + page.selectedVpnName
                        : "Conectar a " + page.selectedSsid
                    elide: Text.ElideRight
                    font.pixelSize: 20; font.weight: Font.DemiBold; color: page.theme.colors.on_surface
                }
                Text {
                    width: parent.width
                    text: page.promptKind === "vpn"
                        ? "Introduce la contraseña o secreto del perfil VPN. Se envía a NetworkManager sin mostrarse ni guardarse."
                        : "Deja la contraseña vacía para usar una conexión guardada."
                    wrapMode: Text.WordWrap
                    font.pixelSize: 14; color: page.theme.colors.on_surface_variant
                }
                Rectangle {
                    width: parent.width; height: 44; radius: 12
                    color: page.theme.colors.secondary_container
                    border.width: passwordInput.activeFocus ? 2 : 0
                    border.color: page.theme.colors.primary
                    TextInput {
                        id: passwordInput
                        anchors.fill: parent; anchors.margins: 10
                        echoMode: TextInput.Password
                        inputMethodHints: Qt.ImhHiddenText | Qt.ImhSensitiveData | Qt.ImhNoPredictiveText
                        color: page.theme.colors.on_secondary_container
                        font.pixelSize: 18; clip: true
                        readonly property bool gamepadFocusable: page.passwordPrompt
                        function gamepadActivate() { page.textEntryRequested(passwordInput, text, true) }
                        function applyVirtualText(value) { text = value }
                        onAccepted: page.submitPassword()
                        Keys.onEscapePressed: page.cancelPassword()
                    }
                }
                Text {
                    width: parent.width
                    visible: page.promptError.length > 0
                    text: page.promptError
                    color: page.theme.colors.on_surface_variant
                    font.pixelSize: 14
                    wrapMode: Text.WordWrap
                }
                Item {
                    width: parent.width
                    height: 42
                    Row {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 8
                        Repeater {
                            model: ["Cancelar", "Conectar"]
                            delegate: Rectangle {
                                id: promptButton
                                required property string modelData
                                readonly property bool gamepadFocusable: page.passwordPrompt
                                function gamepadActivate() {
                                    if (promptButton.modelData === "Cancelar") page.cancelPassword()
                                    else page.submitPassword()
                                }
                                width: 104; height: 42; radius: 21
                                color: promptButton.modelData === "Conectar"
                                    ? page.theme.colors.primary
                                    : page.theme.colors.secondary_container
                                border.width: activeFocus ? 2 : 0
                                border.color: page.theme.colors.on_surface
                                activeFocusOnTab: page.passwordPrompt
                                Text {
                                    anchors.centerIn: parent; text: promptButton.modelData
                                    color: promptButton.modelData === "Conectar"
                                        ? page.theme.colors.on_primary
                                        : page.theme.colors.on_secondary_container
                                    font.pixelSize: 15
                                }
                                MouseArea { anchors.fill: parent; onClicked: promptButton.gamepadActivate() }
                                Keys.onPressed: function(event) {
                                    if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
                                        promptButton.gamepadActivate()
                                        event.accepted = true
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
        onVisibleChanged: if (visible) passwordInput.forceActiveFocus()
    }
}
