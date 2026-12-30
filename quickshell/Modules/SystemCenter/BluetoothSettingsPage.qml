pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io

Item {
    id: page
    required property var theme
    property var simulator: null
    property bool reduceMotion: !!theme && theme.reduceMotion === true
    property bool showBack: true
    signal backRequested()

    readonly property bool simulated: !!simulator && simulator.simulationEnabled
    readonly property bool isolatedSession: Quickshell.env("ASTER_ISOLATED_NIRI") === "1"
    readonly property bool hostWritesAllowed: !simulated && !isolatedSession

    property bool bluetoothKnown: false
    property bool bluetoothOn: false
    property string controllerName: ""
    property var devices: []
    property bool hasProbed: false
    property string statusError: ""
    property string activeActionMac: ""
    property string activeActionLabel: ""
    property string writeFailureKind: ""
    property string pairTargetMac: ""
    property string pairTargetName: ""
    property string pairPromptMode: ""
    property string pairPromptTitle: ""
    property string pairPromptMessage: ""
    property string pairPromptError: ""
    property string pairFailureKind: ""
    property bool pairCompleted: false
    property bool pairFailed: false
    property bool pairCancelled: false
    property int pairOutputCursor: 0
    property int pairErrorCursor: 0

    readonly property bool probing: btProbe.running || btList.running || btPaired.running || btConnected.running
    readonly property bool scanning: btScan.running
    readonly property bool writing: btWrite.running
    readonly property bool pairing: pairProcess.running
    readonly property bool busy: probing || writing || pairing || pairingPromptActive
    readonly property bool pairingPromptActive: pairPromptMode.length > 0

    readonly property var pairedDevices: devices
        .filter(function(d) { return d.paired })
        .sort(function(a, b) {
            return Number(b.connected) - Number(a.connected) || a.name.localeCompare(b.name)
        })
    readonly property var availableDevices: devices
        .filter(function(d) { return !d.paired })
        .sort(function(a, b) { return a.name.localeCompare(b.name) })

    readonly property string adapterSummary: {
        if (simulated) return "Deshabilitado en modo simulación."
        if (isolatedSession) return "Control deshabilitado en la sesión aislada."
        if (!hasProbed && probing) return "Consultando adaptador…"
        if (!bluetoothKnown) return "No se detectó un adaptador Bluetooth o bluetoothctl no está disponible."
        if (writing && activeActionLabel === "power") return bluetoothOn ? "Apagando…" : "Activando…"
        if (pairing && activeActionLabel === "pair") {
            if (pairPromptMode === "confirm") return "Esperando confirmación…"
            if (pairPromptMode === "secret") return "Esperando código…"
            return "Emparejando…"
        }
        return bluetoothOn
            ? ("Activado" + (controllerName ? " · " + controllerName : ""))
            : "Apagado"
    }

    function isValidMac(mac) {
        return /^[0-9A-F:]{17}$/i.test(String(mac || ""))
    }

    function mergeDeviceFlags(sourceRows, text, flagName) {
        const upper = String(text || "").toUpperCase()
        return sourceRows.map(function(d) {
            const matched = upper.includes(d.id.toUpperCase())
            const updated = Object.assign({}, d)
            updated[flagName] = matched
            return updated
        })
    }

    function refresh(clearError) {
        if (simulated) {
            bluetoothKnown = false
            bluetoothOn = false
            controllerName = ""
            devices = []
            hasProbed = true
            return
        }
        if (probing || writing || pairing || pairingPromptActive) return
        if (clearError === true) statusError = ""
        btProbe.running = true
    }

    function setPowered(enabled) {
        if (!hostWritesAllowed || !bluetoothKnown || busy) return
        statusError = ""
        writeFailureKind = ""
        activeActionMac = ""
        activeActionLabel = "power"
        btWrite.command = ["bluetoothctl", "power", enabled ? "on" : "off"]
        btWrite.running = true
    }

    function toggleScan() {
        if (!hostWritesAllowed || !bluetoothKnown || !bluetoothOn || writing || pairing) return
        if (scanning) {
            btScan.running = false
            return
        }
        statusError = ""
        btScan.running = true
    }

    function runDeviceAction(device) {
        if (!hostWritesAllowed || !bluetoothOn || busy || !device || !isValidMac(device.id)) return
        if (!device.paired) {
            startPairing(device)
            return
        }
        const action = device.connected ? "disconnect" : "connect"
        statusError = ""
        writeFailureKind = ""
        activeActionMac = device.id
        activeActionLabel = action
        btWrite.command = ["bluetoothctl", action, device.id]
        btWrite.running = true
    }

    function actionHint(device) {
        if (pairing && activeActionMac === device.id) {
            if (pairPromptMode === "confirm") return "Confirma en pantalla…"
            if (pairPromptMode === "secret") return "Introduce el código…"
            return "Emparejando…"
        }
        if (writing && activeActionMac === device.id) {
            if (activeActionLabel === "disconnect") return "Desconectando…"
            if (activeActionLabel === "connect") return "Conectando…"
            return "Emparejando…"
        }
        if (device.connected) return "Desconectar"
        if (device.paired) return "Conectar"
        return "Emparejar"
    }

    function classifyBlueZFailure(raw) {
        const text = String(raw || "").toLowerCase()
        if (!text) return ""
        if (text.includes("alreadyexists") || text.includes("already exists")) return "exists"
        if (text.includes("authenticationfailed") || text.includes("authentication failed")) return "auth"
        if (text.includes("authenticationcanceled") || text.includes("authenticationrejected") ||
            text.includes("canceled") || text.includes("cancelled") || text.includes("rejected"))
            return "canceled"
        if (text.includes("pagenttimeout") || text.includes("page timeout") ||
            text.includes("timed out") || text.includes("timeout"))
            return "timeout"
        if (text.includes("connectionattemptfailed") || text.includes("connection failed"))
            return "connection"
        if (text.includes("notready") || text.includes("not ready") ||
            text.includes("not available") || text.includes("no default controller"))
            return "unavailable"
        if (text.includes("no agent") || text.includes("agent")) return "agent"
        if (text.includes("authentication")) return "auth"
        return "failed"
    }

    function bluezMessage(kind) {
        if (kind === "auth")
            return "El dispositivo rechazó la autenticación. Comprueba que esté en modo de emparejamiento."
        if (kind === "canceled")
            return "El emparejamiento se canceló o fue rechazado."
        if (kind === "exists")
            return "El dispositivo ya estaba emparejado. Se actualizará la lista."
        if (kind === "timeout")
            return "El dispositivo no respondió a tiempo. Acércate e inténtalo de nuevo."
        if (kind === "connection")
            return "No se pudo establecer la conexión con el dispositivo."
        if (kind === "unavailable")
            return "El adaptador Bluetooth no está disponible o no está listo."
        if (kind === "agent")
            return "No se pudo registrar el agente de emparejamiento de esta página."
        return "No se pudo emparejar con el dispositivo."
    }

    function actionErrorMessage(label, kind) {
        if (label === "power")
            return "No se pudo cambiar el estado del adaptador Bluetooth."
        if (label === "connect")
            return "No se pudo conectar al dispositivo Bluetooth."
        if (label === "disconnect")
            return "No se pudo desconectar el dispositivo Bluetooth."
        if (label === "pair")
            return bluezMessage(kind || "failed")
        return "No se pudo completar la operación Bluetooth."
    }

    function resetPairOutput() {
        pairOutputCursor = 0
        pairErrorCursor = 0
        pairFailureKind = ""
        pairPromptMode = ""
        pairPromptTitle = ""
        pairPromptMessage = ""
        pairPromptError = ""
        if (pairInput) pairInput.text = ""
    }

    function startPairing(device) {
        if (!hostWritesAllowed || !bluetoothOn || busy || !device || !isValidMac(device.id)) return
        if (btScan.running) btScan.running = false
        statusError = ""
        writeFailureKind = ""
        activeActionMac = device.id
        activeActionLabel = "pair"
        pairTargetMac = device.id
        pairTargetName = device.name || device.id
        pairCompleted = false
        pairFailed = false
        pairCancelled = false
        resetPairOutput()
        pairProcess.running = true
    }

    function cancelPairing() {
        const wasRunning = pairProcess.running
        if (wasRunning) {
            pairCancelled = true
            pairProcess.running = false
        }
        pairExitGuard.stop()
        pairPromptMode = ""
        pairPromptTitle = ""
        pairPromptMessage = ""
        pairPromptError = ""
        if (pairInput) pairInput.text = ""
        activeActionMac = ""
        activeActionLabel = ""
        pairTargetMac = ""
        pairTargetName = ""
        if (!wasRunning) {
            pairCompleted = false
            pairFailed = false
            pairCancelled = false
            pairOutputCursor = 0
            pairErrorCursor = 0
        }
    }

    function rejectPairPrompt() {
        cancelPairing()
        statusError = "Emparejamiento rechazado."
    }

    function finishPairingSuccess() {
        if (pairCompleted || pairFailed || pairCancelled) return
        pairCompleted = true
        statusError = ""
        pairPromptMode = ""
        pairPromptError = ""
        if (pairInput) pairInput.text = ""
        if (pairProcess.running) pairProcess.write("quit\n")
        pairExitGuard.restart()
    }

    function finishPairingFailure(kind) {
        if (pairCompleted || pairFailed || pairCancelled) return
        pairFailed = true
        pairFailureKind = kind || "failed"
        statusError = bluezMessage(pairFailureKind)
        pairPromptMode = ""
        pairPromptError = ""
        if (pairInput) pairInput.text = ""
        if (pairProcess.running) pairProcess.write("quit\n")
        pairExitGuard.restart()
    }

    function finishPairProcess(exitCode) {
        const cancelled = pairCancelled
        const completed = pairCompleted
        const failed = pairFailed
        if (!cancelled && !completed && !failed) {
            if (pairFailureKind.length || statusError.length === 0)
                statusError = bluezMessage(pairFailureKind || "failed")
        }
        pairPromptMode = ""
        pairPromptTitle = ""
        pairPromptMessage = ""
        pairPromptError = ""
        if (pairInput) pairInput.text = ""
        activeActionMac = ""
        activeActionLabel = ""
        pairTargetMac = ""
        pairTargetName = ""
        pairCompleted = false
        pairFailed = false
        pairCancelled = false
        pairFailureKind = ""
        pairOutputCursor = 0
        pairErrorCursor = 0
        if (page.visible) Qt.callLater(page.refresh)
    }

    function findPairEvent(text) {
        let best = null
        function consider(match, type, extra) {
            if (!match) return
            const candidate = Object.assign({index: match.index, length: match[0].length, type: type}, extra || {})
            if (!best || candidate.index < best.index) best = candidate
        }
        consider(/Pairing successful/i.exec(text), "success")
        consider(/Failed to pair[^\n]*/i.exec(text), "failure")
        consider(/org\.bluez\.Error\.[A-Za-z]+[^\n]*/i.exec(text), "failure")
        const passkey = /Confirm passkey (\d{1,6})\s*\(yes\/no\)\s*:?/i.exec(text)
        consider(passkey, "confirm", {passkey: passkey ? passkey[1] : null})
        consider(/(?:Confirm|Authorize|Request confirmation|Accept pairing)[^\n]*\(yes\/no\)\s*:?/i.exec(text), "confirm")
        consider(/Enter PIN code\s*:?/i.exec(text), "secret", {kind: "pin"})
        consider(/Enter passkey[^:\n]*:\s*/i.exec(text), "secret", {kind: "passkey"})
        return best
    }

    function handlePairOutput(raw) {
        if (pairCancelled || pairCompleted || pairFailed) return
        const clean = String(raw || "").replace(/\x1b\[[0-9;]*[A-Za-z]/g, "")
        if (clean.length < pairOutputCursor) pairOutputCursor = 0
        let cursor = pairOutputCursor
        let guard = 0
        while (cursor < clean.length && guard < 12) {
            guard++
            const rest = clean.slice(cursor)
            const event = findPairEvent(rest)
            if (!event) break
            cursor = cursor + event.index + event.length
            if (event.type === "success") {
                pairOutputCursor = clean.length
                finishPairingSuccess()
                break
            }
            if (event.type === "failure") {
                pairOutputCursor = clean.length
                finishPairingFailure(classifyBlueZFailure(rest.slice(event.index, event.index + event.length)))
                break
            }
            if (event.type === "confirm") {
                pairOutputCursor = cursor
                if (!pairPromptMode.length) {
                    pairPromptMode = "confirm"
                    pairPromptTitle = "Confirmar emparejamiento"
                    pairPromptMessage = event.passkey
                        ? "Comprueba que el código " + event.passkey + " coincide con «" + pairTargetName + "»."
                        : "«" + pairTargetName + "» solicita confirmación para emparejarse."
                    pairPromptError = ""
                }
                break
            }
            if (event.type === "secret") {
                pairOutputCursor = cursor
                if (!pairPromptMode.length) {
                    pairPromptMode = "secret"
                    pairPromptTitle = event.kind === "pin" ? "PIN de emparejamiento" : "Clave de emparejamiento"
                    pairPromptMessage = event.kind === "pin"
                        ? "Introduce el PIN que muestra «" + pairTargetName + "»."
                        : "Introduce la clave numérica que muestra «" + pairTargetName + "»."
                    pairPromptError = ""
                    if (pairInput) pairInput.text = ""
                }
                break
            }
        }
    }

    function handlePairDiagnostic(raw) {
        if (pairCancelled || pairCompleted || pairFailed) return
        const clean = String(raw || "").replace(/\x1b\[[0-9;]*[A-Za-z]/g, "")
        if (clean.length < pairErrorCursor) pairErrorCursor = 0
        const rest = clean.slice(pairErrorCursor)
        const match = /Failed to pair[^\n]*|org\.bluez\.Error\.[A-Za-z]+[^\n]*/i.exec(rest)
        if (!match) return
        pairErrorCursor = pairErrorCursor + match.index + match[0].length
        finishPairingFailure(classifyBlueZFailure(match[0]))
    }

    function acceptPairPrompt() {
        if (pairPromptMode === "confirm") {
            pairPromptMode = ""
            if (pairProcess.running) pairProcess.write("yes\n")
            else cancelPairing()
            return
        }
        if (pairPromptMode === "secret") {
            const value = pairInput.text
            if (!value.length) {
                pairPromptError = "Introduce el código solicitado."
                return
            }
            pairPromptMode = ""
            pairPromptError = ""
            pairInput.text = ""
            if (pairProcess.running) pairProcess.write(value + "\n")
            else cancelPairing()
        }
    }

    function pressPairKey(key) {
        if (pairPromptMode !== "secret") return
        if (key === "Borrar") {
            pairInput.text = pairInput.text.slice(0, -1)
            return
        }
        if (key === "Aceptar") {
            acceptPairPrompt()
            return
        }
        if (pairInput.text.length < 16) pairInput.text += key
    }

    onPairPromptModeChanged: {
        if (pairPromptMode === "secret") {
            Qt.callLater(function() {
                if (page.pairPromptMode === "secret") pairInput.forceActiveFocus()
            })
        } else if (pairPromptMode === "confirm") {
            Qt.callLater(function() {
                if (page.pairPromptMode !== "confirm") return
                const target = dialogButtons.itemAt(1) || dialogButtons.itemAt(0)
                if (target) target.forceActiveFocus()
            })
        }
    }

    onVisibleChanged: {
        if (visible) Qt.callLater(page.refresh)
        else {
            if (scanning) btScan.running = false
            if (pairing || pairingPromptActive) cancelPairing()
        }
    }

    Component.onCompleted: if (visible) refresh()
    Component.onDestruction: if (pairProcess.running) pairProcess.running = false

    Connections {
        target: page.Window.window
        function onActiveFocusItemChanged() {
            if (!page.pairingPromptActive || !page.Window.window) return
            let item = page.Window.window.activeFocusItem
            let inside = false
            while (item) {
                if (item === page) { inside = true; break }
                item = item.parent
            }
            if (!inside) page.cancelPairing()
        }
    }

    Process {
        id: btProbe
        command: ["bluetoothctl", "show"]
        stdout: StdioCollector {
            onStreamFinished: {
                const known = /Controller [0-9A-F:]{17}/i.test(text)
                const powered = /Powered:\s*yes/i.test(text)
                const nameMatch = /^\s*Name:\s*(.+)$/im.exec(text)
                page.bluetoothKnown = known
                page.bluetoothOn = known && powered
                page.controllerName = nameMatch ? nameMatch[1].trim() : ""
                page.hasProbed = true
                if (!known || !powered) page.devices = []
            }
        }
        stderr: StdioCollector {}
        // qmllint disable signal-handler-parameters
        onExited: function(exitCode) {
            page.hasProbed = true
            if (exitCode !== 0) {
                page.bluetoothKnown = false
                page.bluetoothOn = false
                page.controllerName = ""
                page.devices = []
                page.statusError = "No se pudo consultar el estado de Bluetooth con bluetoothctl."
            } else if (page.bluetoothOn && !btList.running) {
                btList.running = true
            }
        }
        // qmllint enable signal-handler-parameters
    }

    Process {
        id: btList
        command: ["bluetoothctl", "devices"]
        stdout: StdioCollector {
            onStreamFinished: {
                const rows = []
                const lines = text.split("\n")
                for (let i = 0; i < lines.length; ++i) {
                    const m = /^Device ([0-9A-F:]{17}) (.+)$/i.exec(lines[i].trim())
                    if (m) {
                        rows.push({
                            id: m[1],
                            name: m[2].trim() || m[1],
                            paired: false,
                            connected: false
                        })
                    }
                }
                page.devices = rows
            }
        }
        stderr: StdioCollector {}
        // qmllint disable signal-handler-parameters
        onExited: function(exitCode) {
            if (exitCode === 0 && page.bluetoothOn && !btPaired.running)
                btPaired.running = true
            else if (exitCode !== 0)
                page.statusError = "No se pudo leer la lista de dispositivos Bluetooth."
        }
        // qmllint enable signal-handler-parameters
    }

    Process {
        id: btPaired
        command: ["bluetoothctl", "devices", "Paired"]
        stdout: StdioCollector {
            onStreamFinished: {
                page.devices = page.mergeDeviceFlags(page.devices, text, "paired")
            }
        }
        // qmllint disable signal-handler-parameters
        onExited: function(exitCode) {
            if (exitCode === 0 && page.bluetoothOn && !btConnected.running)
                btConnected.running = true
        }
        // qmllint enable signal-handler-parameters
    }

    Process {
        id: btConnected
        command: ["bluetoothctl", "devices", "Connected"]
        stdout: StdioCollector {
            onStreamFinished: {
                page.devices = page.mergeDeviceFlags(page.devices, text, "connected")
            }
        }
    }

    Process {
        id: btScan
        command: ["bluetoothctl", "--timeout", "8", "scan", "on"]
        stderr: StdioCollector {}
        // qmllint disable signal-handler-parameters
        onExited: function(exitCode) {
            if (exitCode !== 0 && !page.statusError)
                page.statusError = "No se pudo completar el escaneo de dispositivos."
            if (page.visible && page.bluetoothOn && !btList.running && !btWrite.running &&
                !page.pairing && !page.pairingPromptActive)
                btList.running = true
        }
        // qmllint enable signal-handler-parameters
    }

    Process {
        id: btWrite
        stderr: StdioCollector {
            waitForEnd: false
            onDataChanged: page.writeFailureKind = page.classifyBlueZFailure(text)
        }
        // qmllint disable signal-handler-parameters
        onExited: function(exitCode) {
            const label = page.activeActionLabel
            const failure = page.writeFailureKind
            page.writeFailureKind = ""
            page.activeActionMac = ""
            page.activeActionLabel = ""
            if (exitCode !== 0)
                page.statusError = page.actionErrorMessage(label, failure)
            if (page.visible) Qt.callLater(page.refresh)
        }
        // qmllint enable signal-handler-parameters
    }

    Process {
        id: pairProcess
        command: ["bluetoothctl"]
        stdinEnabled: true
        onStarted: {
            if (page.pairCancelled || !page.pairTargetMac) return
            write("agent KeyboardDisplay\n")
            write("default-agent\n")
            write("pair " + page.pairTargetMac + "\n")
        }
        stdout: StdioCollector {
            waitForEnd: false
            onDataChanged: page.handlePairOutput(text)
        }
        stderr: StdioCollector {
            waitForEnd: false
            onDataChanged: page.handlePairDiagnostic(text)
        }
        // qmllint disable signal-handler-parameters
        onExited: function(exitCode) {
            pairExitGuard.stop()
            page.finishPairProcess(exitCode)
        }
        // qmllint enable signal-handler-parameters
    }

    Timer {
        id: pairExitGuard
        interval: 900
        repeat: false
        onTriggered: if (pairProcess.running) pairProcess.running = false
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
                    readonly property bool gamepadFocusable: visible && !page.pairingPromptActive
                    function gamepadActivate() { if (gamepadFocusable) page.backRequested() }
                    activeFocusOnTab: visible && !page.pairingPromptActive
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
                        enabled: page.showBack && !page.pairingPromptActive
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
                    text: "Bluetooth"
                    color: page.theme.colors.on_surface
                    font.pixelSize: 30
                    font.weight: Font.Bold
                    elide: Text.ElideRight
                }
            }

            Text {
                width: parent.width
                text: "Control del adaptador y emparejamiento mediante bluetoothctl y el agente BlueZ de esta página."
                color: page.theme.colors.on_surface_variant
                font.pixelSize: 15
                wrapMode: Text.WordWrap
            }

            SettingAction {
                theme: page.theme
                label: "Bluetooth"
                description: page.adapterSummary
                checked: page.bluetoothOn
                trailing: !page.bluetoothKnown ? "—" : (page.bluetoothOn ? "Sí" : "No")
                enabled: page.hostWritesAllowed && page.bluetoothKnown && !page.busy
                onTriggered: page.setPowered(!page.bluetoothOn)
            }

            Row {
                width: parent.width
                spacing: 10

                SettingAction {
                    width: Math.max(1, (parent.width - parent.spacing) / 2)
                    theme: page.theme
                    label: page.scanning ? "Detener búsqueda" : "Buscar dispositivos"
                    description: page.scanning ? "Escaneando durante 8 segundos…" : "Descubre dispositivos cercanos."
                    trailing: page.scanning ? "…" : "↻"
                    enabled: page.hostWritesAllowed && page.bluetoothKnown && page.bluetoothOn &&
                        !page.writing && !page.pairing && !page.pairingPromptActive
                    onTriggered: page.toggleScan()
                }

                SettingAction {
                    width: Math.max(1, (parent.width - parent.spacing) / 2)
                    theme: page.theme
                    label: page.probing ? "Actualizando…" : "Actualizar estado"
                    description: "Relee adaptador y dispositivos."
                    trailing: page.probing ? "…" : "›"
                    enabled: !page.simulated && !page.busy
                    onTriggered: page.refresh(true)
                }
            }

            Rectangle {
                width: parent.width
                visible: page.statusError.length > 0
                implicitHeight: errorLabel.implicitHeight + 24
                radius: 16
                color: page.theme.colors.secondary_container

                Text {
                    id: errorLabel
                    x: 16
                    y: 12
                    width: Math.max(1, parent.width - 32)
                    text: page.statusError
                    color: page.theme.colors.on_secondary_container
                    font.pixelSize: 14
                    wrapMode: Text.WordWrap
                }
            }

            Text {
                width: parent.width
                topPadding: 4
                text: "Dispositivos emparejados"
                color: page.theme.colors.on_surface
                font.pixelSize: 20
                font.weight: Font.DemiBold
                elide: Text.ElideRight
            }

            Text {
                width: parent.width
                visible: page.pairedDevices.length === 0
                text: !page.hostWritesAllowed
                    ? "Lectura y control no disponibles en esta sesión."
                    : !page.bluetoothKnown
                        ? "Sin adaptador Bluetooth detectado."
                        : !page.bluetoothOn
                            ? "Activa Bluetooth para ver tus dispositivos emparejados."
                            : page.probing
                                ? "Consultando dispositivos emparejados…"
                                : "No hay dispositivos emparejados."
                color: page.theme.colors.on_surface_variant
                font.pixelSize: 14
                wrapMode: Text.WordWrap
            }

            Repeater {
                model: page.bluetoothOn ? page.pairedDevices : []
                delegate: SettingAction {
                    id: pairedRow
                    required property var modelData
                    width: body.width
                    theme: page.theme
                    label: pairedRow.modelData.name
                    description: (pairedRow.modelData.connected ? "Conectado · " : "Emparejado · ") + pairedRow.modelData.id
                    checked: pairedRow.modelData.connected
                    trailing: page.actionHint(pairedRow.modelData)
                    enabled: page.hostWritesAllowed && page.bluetoothOn && !page.busy
                    onTriggered: page.runDeviceAction(pairedRow.modelData)
                }
            }

            Text {
                width: parent.width
                topPadding: 4
                text: "Dispositivos disponibles"
                color: page.theme.colors.on_surface
                font.pixelSize: 20
                font.weight: Font.DemiBold
                elide: Text.ElideRight
            }

            Text {
                width: parent.width
                visible: page.availableDevices.length === 0
                text: !page.hostWritesAllowed
                    ? "Búsqueda y emparejamiento deshabilitados en esta sesión."
                    : !page.bluetoothKnown
                        ? "Sin adaptador Bluetooth detectado."
                        : !page.bluetoothOn
                            ? "Activa Bluetooth para buscar dispositivos cercanos."
                            : page.scanning
                                ? "Buscando dispositivos cercanos…"
                                : "No se encontraron dispositivos nuevos. Pulsa «Buscar dispositivos»."
                color: page.theme.colors.on_surface_variant
                font.pixelSize: 14
                wrapMode: Text.WordWrap
            }

            Repeater {
                model: page.bluetoothOn ? page.availableDevices : []
                delegate: SettingAction {
                    id: availableRow
                    required property var modelData
                    width: body.width
                    theme: page.theme
                    label: availableRow.modelData.name
                    description: "Disponible · " + availableRow.modelData.id
                    checked: false
                    trailing: page.actionHint(availableRow.modelData)
                    enabled: page.hostWritesAllowed && page.bluetoothOn && !page.busy
                    onTriggered: page.runDeviceAction(availableRow.modelData)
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
                        text: "Proveedor: bluetoothctl (BlueZ) con agente KeyboardDisplay en esta página. Las confirmaciones, PIN y claves se introducen aquí, se ocultan y no se escriben en registros ni se guardan. La eliminación de emparejamientos sigue fuera de esta página."
                        color: page.theme.colors.on_surface_variant
                        font.pixelSize: 13
                        wrapMode: Text.WordWrap
                    }
                }
            }
        }
    }

    Rectangle {
        id: pairOverlay
        anchors.fill: parent
        visible: page.pairPromptMode.length > 0
        z: 10
        color: Qt.alpha(page.theme.colors.scrim, 0.72)
        MouseArea { anchors.fill: parent }
        Rectangle {
            anchors.centerIn: parent
            width: Math.min(parent.width - 32, 430)
            implicitHeight: pairColumn.implicitHeight + 40
            radius: 24
            color: page.theme.colors.surface_container_high
            MouseArea { anchors.fill: parent }
            Column {
                id: pairColumn
                x: 20; y: 20
                width: parent.width - 40
                spacing: 10
                Text {
                    width: parent.width
                    text: page.pairPromptTitle
                    color: page.theme.colors.on_surface
                    font.pixelSize: 20
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                }
                Text {
                    width: parent.width
                    text: page.pairPromptMessage
                    color: page.theme.colors.on_surface_variant
                    font.pixelSize: 14
                    wrapMode: Text.WordWrap
                }
                Rectangle {
                    visible: page.pairPromptMode === "secret"
                    width: parent.width
                    height: 44
                    radius: 12
                    color: page.theme.colors.secondary_container
                    border.width: pairInput.activeFocus ? 2 : 0
                    border.color: page.theme.colors.primary
                    TextInput {
                        id: pairInput
                        anchors.fill: parent
                        anchors.margins: 10
                        echoMode: TextInput.Password
                        inputMethodHints: Qt.ImhHiddenText | Qt.ImhSensitiveData | Qt.ImhNoPredictiveText
                        color: page.theme.colors.on_secondary_container
                        font.pixelSize: 18
                        clip: true
                        enabled: page.pairPromptMode === "secret"
                        readonly property bool gamepadFocusable: visible
                        function gamepadActivate() { pairInput.forceActiveFocus() }
                        function applyVirtualText(value) { text = value }
                        onAccepted: page.acceptPairPrompt()
                        Keys.onEscapePressed: page.cancelPairing()
                    }
                }
                Text {
                    width: parent.width
                    visible: page.pairPromptError.length > 0
                    text: page.pairPromptError
                    color: page.theme.colors.on_surface_variant
                    font.pixelSize: 14
                    wrapMode: Text.WordWrap
                }
                Grid {
                    visible: page.pairPromptMode === "secret"
                    width: parent.width
                    columns: 3
                    spacing: 8
                    Repeater {
                        model: ["1", "2", "3", "4", "5", "6", "7", "8", "9", "Borrar", "0", "Aceptar"]
                        delegate: Rectangle {
                            id: keyButton
                            required property string modelData
                            readonly property bool gamepadFocusable: page.pairPromptMode === "secret"
                            function gamepadActivate() { page.pressPairKey(keyButton.modelData) }
                            width: (pairColumn.width - 16) / 3
                            height: 42
                            radius: 12
                            activeFocusOnTab: page.pairPromptMode === "secret"
                            color: keyButton.modelData === "Aceptar"
                                ? page.theme.colors.primary
                                : page.theme.colors.secondary_container
                            border.width: activeFocus ? 2 : 0
                            border.color: page.theme.colors.on_surface
                            Text {
                                anchors.centerIn: parent
                                text: keyButton.modelData
                                color: keyButton.modelData === "Aceptar"
                                    ? page.theme.colors.on_primary
                                    : page.theme.colors.on_secondary_container
                                font.pixelSize: 15
                            }
                            MouseArea {
                                anchors.fill: parent
                                onClicked: {
                                    keyButton.forceActiveFocus()
                                    keyButton.gamepadActivate()
                                }
                            }
                            Keys.onPressed: function(event) {
                                if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
                                    keyButton.gamepadActivate()
                                    event.accepted = true
                                }
                            }
                        }
                    }
                }
                Item {
                    width: parent.width
                    height: 42
                    Row {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 8
                        Repeater {
                            id: dialogButtons
                            model: page.pairPromptMode === "confirm" ? ["Rechazar", "Confirmar"] : ["Cancelar"]
                            delegate: Rectangle {
                                id: dialogButton
                                required property string modelData
                                readonly property bool gamepadFocusable: page.pairPromptMode.length > 0
                                function gamepadActivate() {
                                    if (dialogButton.modelData === "Rechazar") page.rejectPairPrompt()
                                    else if (dialogButton.modelData === "Cancelar") page.cancelPairing()
                                    else page.acceptPairPrompt()
                                }
                                width: dialogButton.modelData === "Confirmar" ? 112 : 104
                                height: 42
                                radius: 21
                                activeFocusOnTab: page.pairPromptMode.length > 0
                                color: dialogButton.modelData === "Confirmar"
                                    ? page.theme.colors.primary
                                    : page.theme.colors.secondary_container
                                border.width: activeFocus ? 2 : 0
                                border.color: page.theme.colors.on_surface
                                Text {
                                    anchors.centerIn: parent
                                    text: dialogButton.modelData
                                    color: dialogButton.modelData === "Confirmar"
                                        ? page.theme.colors.on_primary
                                        : page.theme.colors.on_secondary_container
                                    font.pixelSize: 15
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    onClicked: {
                                        dialogButton.forceActiveFocus()
                                        dialogButton.gamepadActivate()
                                    }
                                }
                                Keys.onPressed: function(event) {
                                    if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
                                        dialogButton.gamepadActivate()
                                        event.accepted = true
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
