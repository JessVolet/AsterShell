pragma ComponentBehavior: Bound
import QtQuick
import "../../Services/System"
import Quickshell.Io

Item {
    id: page
    required property var theme
    property var simulator: null
    readonly property bool simulated: !!simulator && simulator.simulationEnabled
    signal backRequested()
    signal textEntryRequested(var field, string value, bool secret)
    property var networks: []
    property string scanError: ""
    property string connectionError: ""
    function syncSimulatedNetworks() {
        const data=simulator ? simulator.snapshot : null
        networks=wifiEnabled && data && data.network ? data.network.networks : []
    }
    readonly property bool working: network.busy || scanner.running || connector.running
    readonly property bool wifiEnabled: network.wifiState === "enabled"
    readonly property bool wifiKnown: network.wifiState !== "unknown"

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
    function refresh() {
        network.refresh()
        if (!simulated && wifiEnabled && !scanner.running && !connector.running) scanner.running = true
    }
    property string selectedSsid: ""
    property bool passwordPrompt: false
    readonly property var promptScope: promptOverlay
    // Held only until the child process starts. Never included in command arguments.
    property string pendingPassword: ""
    function connectTo(entry) {
        if (working || !wifiEnabled || !entry || !entry.ssid) return
        if (entry.security && entry.security !== "--") {
            if (entry.security.indexOf("802.1X") >= 0) {
                connectionError = "Esta red requiere configuración empresarial en NetworkManager."
                return
            }
            selectedSsid = entry.ssid
            passwordPrompt = true
        } else startConnection(entry.ssid, "")
    }
    function cancelPassword() {
        passwordInput.text = ""
        pendingPassword = ""
        passwordPrompt = false
        selectedSsid = ""
    }
    function submitPassword() {
        if (working || !wifiEnabled || !selectedSsid) return
        const ssid = selectedSsid
        const password = passwordInput.text
        passwordInput.text = ""
        passwordPrompt = false
        selectedSsid = ""
        startConnection(ssid, password)
    }
    function startConnection(ssid, password) {
        connectionError = ""
        if (simulated) {
            const entry=networks.find(function(n) { return n.ssid === ssid })
            simulator.post("/api/network",{connected:true,ssid:ssid,security:entry ? entry.security : "--",signal:entry ? entry.signal : 0})
            pendingPassword = ""
            return
        }
        pendingPassword = password
        connector.command = password
            ? ["nmcli", "--ask", "--wait", "20", "device", "wifi", "connect", ssid]
            : ["nmcli", "--wait", "20", "device", "wifi", "connect", ssid]
        connector.stdinEnabled = !!password
        connector.running = true
    }
    onVisibleChanged: {
        if (visible) Qt.callLater(page.refresh)
        else if (passwordPrompt) cancelPassword()
    }
    NetworkControl {
        id: network
        simulator: page.simulator
        active: page.visible
        onWifiStateChanged: {
            if (page.simulated) page.syncSimulatedNetworks()
            else if (page.wifiEnabled && page.visible && !connector.running) scanner.running = true
            else page.networks = []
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
        stderr: StdioCollector { onStreamFinished: page.scanError = text.trim() }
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
        // Do not display process output, which may contain sensitive input.
        // qmllint disable signal-handler-parameters
        onExited: function(exitCode) {
            page.pendingPassword = ""
            if (exitCode !== 0) page.connectionError = "No se pudo conectar. Revisa la contraseña y la configuración de la red."
        }
        // qmllint enable signal-handler-parameters
        onRunningChanged: if (!running && page.visible) Qt.callLater(page.refresh)
    }
    Rectangle {
        x: 24; y: 20; width: 52; height: 52; radius: 26
        readonly property bool gamepadFocusable: true
        function gamepadActivate() { page.backRequested() }
        border.width: activeFocus ? 2 : 0; border.color: page.theme.colors.primary
        color: page.theme.colors.surface_container_high
        Text { anchors.centerIn: parent; text: "‹"; font.pixelSize: 34; color: page.theme.colors.on_surface }
        MouseArea { anchors.fill: parent; onClicked: page.backRequested() }
    }
    Text {
        x: 90; y: 26; text: "Conexiones"
        font.pixelSize: 28; font.weight: Font.DemiBold; color: page.theme.colors.on_surface
    }
    Rectangle {
        x: 24; y: 92; width: parent.width-48; height: 76; radius: 22
        color: page.theme.colors.surface_container_high
        readonly property bool gamepadFocusable: page.wifiKnown && !page.working
        function gamepadActivate() { if (gamepadFocusable) network.setWifi(!page.wifiEnabled) }
        border.width: activeFocus ? 2 : 0; border.color: page.theme.colors.primary
        Text {
            x: 18; y: 12; text: "Wi-Fi"
            font.pixelSize: 20; font.weight: Font.DemiBold; color: page.theme.colors.on_surface
        }
        Text {
            x: 18; y: 40; text: !page.wifiKnown ? "No disponible" : page.wifiEnabled ? "Activado" : "Apagado"
            font.pixelSize: 15; color: page.theme.colors.on_surface_variant
        }
        Rectangle {
            width: 54; height: 30; radius: 15; anchors.right: parent.right; anchors.rightMargin: 18; anchors.verticalCenter: parent.verticalCenter
            color: page.wifiEnabled ? page.theme.colors.primary : page.theme.colors.secondary_container
            Rectangle {
                width: 22; height: 22; radius: 11; y: 4; x: page.wifiEnabled ? 28 : 4
                color: page.wifiEnabled ? page.theme.colors.on_primary : page.theme.colors.on_secondary_container
            }
        }
        MouseArea { anchors.fill: parent; enabled: page.wifiKnown && !page.working; onClicked: network.setWifi(!page.wifiEnabled) }
    }
    Text {
        x: 24; y: 186; text: "Redes disponibles"
        font.pixelSize: 20; font.weight: Font.DemiBold; color: page.theme.colors.on_surface
    }
    Rectangle {
        x: parent.width-126; y: 178; width: 102; height: 38; radius: 19
        readonly property bool gamepadFocusable: page.wifiEnabled && !page.working
        function gamepadActivate() { if (gamepadFocusable) page.refresh() }
        color: page.theme.colors.secondary_container
        border.width: activeFocus ? 2 : 0; border.color: page.theme.colors.primary
        Text { anchors.centerIn: parent; text: "Actualizar"; color: page.theme.colors.on_secondary_container; font.pixelSize: 14 }
        MouseArea { anchors.fill: parent; enabled: page.wifiEnabled && !page.working; onClicked: page.refresh() }
    }
    Text {
        id: statusText
        x: 24; y: 226; width: parent.width-48
        visible: text.length > 0
        text: network.errorText || page.connectionError || page.scanError ||
              (!page.wifiKnown ? "El servicio de Wi-Fi no está disponible." : !page.wifiEnabled ? "Activa Wi-Fi para ver las redes." : page.networks.length === 0 ? (page.working ? "Buscando redes…" : "No se encontraron redes.") : "")
        color: page.theme.colors.on_surface_variant; font.pixelSize: 15; wrapMode: Text.WordWrap
    }
    ListView {
        id: list
        x: 24; y: 232 + (statusText.visible ? statusText.height + 8 : 0)
        width: parent.width-48; height: Math.max(0, parent.height-y-20)
        clip: true; spacing: 8
        model: page.wifiEnabled ? page.networks : []
        delegate: Rectangle {
            id: row
            required property var modelData
            width: list.width; height: 64; radius: 18
            readonly property bool gamepadFocusable: !modelData.active && !page.working
            function gamepadActivate() { if (gamepadFocusable) page.connectTo(modelData.ssid) }
            color: modelData.active ? page.theme.colors.primary_container : page.theme.colors.surface_container_high
            border.width: activeFocus ? 2 : 0; border.color: page.theme.colors.primary
            Text {
                x: 16; y: 8; width: parent.width-32; elide: Text.ElideRight
                text: row.modelData.ssid; font.pixelSize: 18; font.weight: Font.DemiBold
                color: row.modelData.active ? page.theme.colors.on_primary_container : page.theme.colors.on_surface
            }
            Text {
                x: 16; y: 35; width: parent.width-32; elide: Text.ElideRight
                text: (row.modelData.active ? "Conectada · " : "") + row.modelData.signal + "% · " + (row.modelData.security || "Abierta")
                font.pixelSize: 14
                color: row.modelData.active ? page.theme.colors.on_primary_container : page.theme.colors.on_surface_variant
            }
            MouseArea { anchors.fill: parent; enabled: row.gamepadFocusable; onClicked: page.connectTo(row.modelData) }
        }
    }
    Rectangle {
        id: promptOverlay
        anchors.fill: parent
        visible: page.passwordPrompt
        color: Qt.alpha(page.theme.colors.scrim, 0.65)
        MouseArea { anchors.fill: parent }
        Rectangle {
            anchors.centerIn: parent
            width: Math.min(parent.width - 48, 460)
            height: 232; radius: 24
            color: page.theme.colors.surface_container_high
            Text {
                x: 20; y: 16; width: parent.width-40
                text: "Conectar a " + page.selectedSsid
                elide: Text.ElideRight
                font.pixelSize: 20; font.weight: Font.DemiBold; color: page.theme.colors.on_surface
            }
            Text {
                x: 20; y: 49; width: parent.width-40
                text: "Deja la contraseña vacía para usar una conexión guardada."
                wrapMode: Text.WordWrap
                font.pixelSize: 14; color: page.theme.colors.on_surface_variant
            }
            Rectangle {
                x: 20; y: 104; width: parent.width-40; height: 44; radius: 12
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
                    function gamepadActivate() { page.textEntryRequested(passwordInput,text,true) }
                    function applyVirtualText(value) { text=value }
                    onAccepted: page.submitPassword()
                    Keys.onEscapePressed: page.cancelPassword()
                }
            }
            Row {
                anchors.right: parent.right; anchors.rightMargin: 20; y: 169; spacing: 8
                Repeater {
                    model: ["Cancelar", "Conectar"]
                    delegate: Rectangle {
                        id: button
                        required property string modelData
                        readonly property bool gamepadFocusable: page.passwordPrompt
                        function gamepadActivate() {
                            if (modelData === "Cancelar") page.cancelPassword()
                            else page.submitPassword()
                        }
                        width: 104; height: 42; radius: 21
                        color: modelData === "Conectar" ? page.theme.colors.primary : page.theme.colors.secondary_container
                        border.width: activeFocus ? 2 : 0; border.color: page.theme.colors.on_surface
                        Text {
                            anchors.centerIn: parent; text: button.modelData
                            color: button.modelData === "Conectar" ? page.theme.colors.on_primary : page.theme.colors.on_secondary_container
                            font.pixelSize: 15
                        }
                        MouseArea { anchors.fill: parent; onClicked: button.gamepadActivate() }
                    }
                }
            }
        }
        onVisibleChanged: if (visible) passwordInput.forceActiveFocus()
    }

}
