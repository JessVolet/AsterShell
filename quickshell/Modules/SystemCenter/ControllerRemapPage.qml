pragma ComponentBehavior: Bound
import QtQuick
import Quickshell.Io
import "../../Widgets"

Item {
    id: page
    required property var theme
    required property var backend
    property string deviceId: ""
    property string requestId: ""
    property string message: ""
    property var buttons: []
    property var axes: []
    property bool loaded: false
    property string sourceButton: ""
    property string selectedAxis: ""
    property bool dirty: false
    readonly property bool hasUnsaved: dirty
    property bool previewOpen: false
    property bool previewReady: false
    property bool saving: false
    property int remaining: 0
    readonly property bool writable: !!backend.connected && !backend.isolated && !backend.session && !backend.activeGame
    readonly property var codes: ["BTN_SOUTH","BTN_EAST","BTN_NORTH","BTN_WEST","BTN_TL","BTN_TR",
        "BTN_SELECT","BTN_START","BTN_THUMBL","BTN_THUMBR","BTN_DPAD_UP","BTN_DPAD_DOWN","BTN_DPAD_LEFT","BTN_DPAD_RIGHT"]
    readonly property var axisCodes: ["ABS_X","ABS_Y","ABS_RX","ABS_RY"]
    readonly property var axisLabels: ["Izquierdo horizontal","Izquierdo vertical","Derecho horizontal","Derecho vertical"]

    function refresh() {
        if (!backend.connected || requestId) return
        requestId = backend.request("status")
    }
    function readDevice(id) {
        deviceId = id || ""
        loaded = false
        if (deviceId) requestId = backend.request("get_device_remap", {device_id:deviceId})
    }
    function targetFor(code) {
        const rule = buttons.find(r => r.from === code)
        return rule ? rule.to : code
    }
    function assign(code) {
        if (!writable || previewOpen || !sourceButton) return
        const sourceIndex = codes.indexOf(sourceButton)
        const next = buttons.filter(r => r.from !== sourceButton)
        if (code !== sourceButton) next.push({from:sourceButton, to:code})
        buttons = next
        dirty = true
        sourceButton = ""
        message = "Cambio preparado. Pruébalo antes de guardar."
        Qt.callLater(function() {
            const item = sourceRows.itemAt(sourceIndex)
            if (item) {
                item.forceActiveFocus()
                scroll.contentY = Math.max(0, Math.min(item.y, scroll.contentHeight - scroll.height))
            }
        })
    }
    function axisRule(code) {
        return axes.find(r => r.from === code) || {from:code, invert:false, deadzone:0}
    }
    function updateAxis(code, key, value) {
        if (!writable || previewOpen || !axisCodes.includes(code)) return
        const rule = Object.assign({}, axisRule(code))
        rule[key] = value
        const next = axes.filter(r => r.from !== code)
        if (rule.invert || rule.deadzone > 0 || (rule.to && rule.to !== code)) next.push(rule)
        axes = next
        dirty = true
        message = "Cambio preparado. Pruébalo antes de guardar."
    }
    function startPreview() {
        if (!writable || !loaded || !dirty || previewOpen) return
        message = "Conectando con Dconsole…"
        remaining = 5
        previewOpen = true
        countdown.restart()
    }
    function closePreview() {
        previewOpen = false
        previewReady = false
        saving = false
        remaining = 0
        countdown.stop()
    }
    function confirmPreview() {
        const socket = previewLoader.item
        if (!previewReady || saving || !socket || !socket.connected) return
        saving = true
        send(socket, "set_device_remap", "save")
    }
    function send(socket, action, id) {
        socket.write(JSON.stringify({v:1,type:"command",id:id,action:action,device_id:deviceId,
            buttons:buttons,axes:axes}) + "\n")
    }
    onWritableChanged: if (!writable && previewOpen) {
        closePreview()
        message = "Prueba cancelada al cambiar el estado del sistema."
    }
    Component.onCompleted: refresh()
    Connections {
        target: page.backend
        function onConnectedChanged() {
            if (!page.backend.connected) {
                page.closePreview()
                page.requestId = ""
                page.loaded = false
                page.message = "Dconsole se desconectó."
            } else if (!page.dirty) page.refresh()
        }
        function onResponseReceived(id, action, data, error) {
            if (id !== page.requestId) return
            page.requestId = ""
            if (error) { page.message = String(error); return }
            if (action === "status") {
                page.readDevice(data && data.connected ? data.device_id : "")
                if (!page.deviceId) page.message = "No hay mando activo."
            } else if (action === "get_device_remap" && data) {
                page.buttons = Array.isArray(data.buttons) ? data.buttons.slice() : []
                page.axes = Array.isArray(data.axes) ? data.axes.slice() : []
                page.loaded = true
                page.dirty = false
                page.message = ""
            }
        }
        function onEventReceived(topic, payload) {
            if (topic !== "controller.status" || !payload) return
            if (!payload.connected || payload.device_id !== page.deviceId) {
                page.closePreview()
                page.requestId = ""
                page.loaded = false
                page.dirty = false
                page.sourceButton = ""
                page.selectedAxis = ""
                page.readDevice(payload.connected ? payload.device_id : "")
                page.message = "El mando activo cambió."
            }
        }
    }
    Timer {
        id: countdown
        interval: 1000
        repeat: true
        onTriggered: {
            page.remaining--
            if (page.remaining <= 0) {
                const wasSaving = page.saving
                const wasReady = page.previewReady
                page.closePreview()
                page.message = wasSaving ? "No se confirmó el guardado. Recarga para comprobar el estado."
                    : wasReady ? "La prueba terminó. Dconsole restaurará la configuración anterior."
                    : "No se pudo iniciar la conexión de prueba."
            }
        }
    }
    // Dconsole cancels a preview when its owning IPC connection closes.
    Loader {
        id: previewLoader
        active: page.previewOpen
        sourceComponent: Component {
            Socket {
                id: socket
                path: page.backend.socketPath
                Component.onCompleted: connected = true
                onConnectedChanged: {
                    if (connected) page.send(socket, "preview_device_remap", "preview")
                    else if (page.previewOpen) {
                        page.closePreview()
                        page.message = "Se perdió la conexión de prueba."
                    }
                }
                parser: SplitParser {
                    onRead: function(line) {
                        let response
                        try { response = JSON.parse(line) } catch (error) { return }
                        if (response.type !== "response") return
                        if (response.id === "preview") {
                            if (!response.ok) {
                                page.closePreview()
                                page.message = response.error || "No se pudo iniciar la prueba."
                            } else {
                                page.previewReady = true
                                page.remaining = 20
                                countdown.restart()
                                page.message = "Prueba el mando y confirma antes de que termine el tiempo."
                            }
                        } else if (response.id === "save") {
                            page.closePreview()
                            if (response.ok) {
                                page.dirty = false
                                page.message = "Remapeo guardado."
                                page.refresh()
                            } else page.message = response.error || "No se pudo guardar."
                        }
                    }
                }
            }
        }
    }
    SettingsFlickable {
        id: scroll
        anchors.fill: parent
        anchors.margins: 24
        contentWidth: width
        contentHeight: body.implicitHeight + 24
        clip: true
        reduceMotion: page.theme.reduceMotion === true
        Column {
            id: body
            width: scroll.width
            spacing: 10
            Text {
                text: "Remapeo de botones"
                color: page.theme.colors.on_surface
                font.pixelSize: 28
                font.weight: Font.DemiBold
            }
            Text {
                width: parent.width
                text: "Selecciona un botón físico y después su destino. Ajusta también la inversión y la zona muerta de cada eje."
                color: page.theme.colors.on_surface_variant
                wrapMode: Text.WordWrap
            }
            Text {
                width: parent.width
                visible: !!page.message || !page.writable
                text: page.message || "Disponible fuera de la sesión aislada y sin un juego activo."
                color: page.theme.colors.on_surface_variant
                wrapMode: Text.WordWrap
            }
            Repeater {
                id: sourceRows
                model: page.codes
                delegate: SettingAction {
                    required property string modelData
                    theme: page.theme
                    label: modelData
                    description: "Destino · " + page.targetFor(modelData)
                    checked: page.sourceButton === modelData
                    enabled: page.writable && page.loaded && !page.previewOpen
                    onTriggered: {
                        page.sourceButton = modelData
                        Qt.callLater(function() {
                            scroll.contentY = Math.min(Math.max(0, scroll.contentHeight - scroll.height), destinations.y)
                            const item = targetRows.itemAt(0)
                            if (item) item.forceActiveFocus()
                        })
                    }
                }
            }
            Column {
                id: destinations
                visible: !!page.sourceButton
                width: parent.width
                spacing: 8
                Text {
                    text: "Destino de " + page.sourceButton
                    color: page.theme.colors.on_surface
                    font.pixelSize: 20
                }
                Repeater {
                    id: targetRows
                    model: page.codes
                    delegate: SettingAction {
                        required property string modelData
                        theme: page.theme
                        label: modelData
                        onTriggered: page.assign(modelData)
                    }
                }
            }
            Text {
                text: "Ejes analógicos"
                color: page.theme.colors.on_surface
                font.pixelSize: 22
                font.weight: Font.DemiBold
            }
            Repeater {
                model: page.axisCodes
                delegate: SettingAction {
                    required property string modelData
                    required property int index
                    theme: page.theme
                    label: page.axisLabels[index]
                    description: "Zona muerta · " + Math.round((page.axisRule(modelData).deadzone || 0) * 100) + " %"
                    checked: page.selectedAxis === modelData
                    enabled: page.writable && page.loaded && !page.previewOpen
                    onTriggered: page.selectedAxis = page.selectedAxis === modelData ? "" : modelData
                }
            }
            Column {
                width: parent.width
                visible: !!page.selectedAxis
                spacing: 8
                SettingToggle {
                    theme: page.theme
                    label: "Invertir eje"
                    checked: !!page.axisRule(page.selectedAxis).invert
                    enabled: page.writable && !page.previewOpen
                    onToggled: function(checked) { page.updateAxis(page.selectedAxis, "invert", checked) }
                }
                Text {
                    text: "Zona muerta · " + Math.round((page.axisRule(page.selectedAxis).deadzone || 0) * 100) + " %"
                    color: page.theme.colors.on_surface
                }
                TouchSlider {
                    width: parent.width
                    theme: page.theme
                    available: page.writable && !page.previewOpen
                    value: page.axisRule(page.selectedAxis).deadzone || 0
                    onChanged: function(value) { page.updateAxis(page.selectedAxis, "deadzone", Math.min(0.99, value)) }
                }
            }
            SettingAction {
                theme: page.theme
                label: "Probar cambios durante 20 segundos"
                enabled: page.writable && page.dirty && !page.previewOpen && !page.sourceButton
                onTriggered: page.startPreview()
            }
            SettingAction {
                theme: page.theme
                visible: page.previewOpen
                label: "Confirmar y guardar · " + page.remaining + " s"
                enabled: page.previewReady && !page.saving
                onTriggered: page.confirmPreview()
            }
            SettingAction {
                theme: page.theme
                visible: page.previewOpen
                label: "Cancelar prueba"
                onTriggered: { page.closePreview(); page.message = "Prueba cancelada." }
            }
            SettingAction {
                theme: page.theme
                label: "Descartar cambios y recargar"
                enabled: page.loaded && !page.previewOpen
                onTriggered: {
                    page.dirty = false
                    page.sourceButton = ""
                    page.selectedAxis = ""
                    page.readDevice(page.deviceId)
                }
            }
        }
    }
}
