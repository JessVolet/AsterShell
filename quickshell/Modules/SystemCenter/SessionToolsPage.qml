pragma ComponentBehavior: Bound
import QtQuick

Item {
    id: page
    required property var theme
    required property var backend
    property var capture: null
    property string pending: ""
    property string pendingAction: ""
    property string message: ""
    property bool confirmStop: false
    readonly property bool available: backend.connected && !backend.isolated
    function request(action) {
        if (!available || pending) return
        pendingAction = action
        pending = backend.request(action)
        message = ""
    }
    function refresh() {
        if (backend.connected && !pending) {
            pendingAction = "capture.status"
            pending = backend.request("capture.status")
        }
    }
    onVisibleChanged: if (visible) refresh()
    Component.onCompleted: if (visible) refresh()
    Connections {
        target: page.backend
        function onConnectedChanged() {
            page.pending = ""
            page.capture = null
            if (page.backend.connected && page.visible) page.refresh()
        }
        function onResponseReceived(id, action, data, error) {
            if (id !== page.pending) return
            page.pending = ""
            page.pendingAction = ""
            if (error) { page.message = error; return }
            if (action === "capture.status") page.capture = data
            else {
                page.message = "Operación completada."
                page.refresh()
            }
        }
        function onEventReceived(topic, payload) {
            if (page.visible && (topic.startsWith("capture.") || topic.startsWith("session."))) page.refresh()
        }
    }
    SettingsFlickable {
        id: scroll
        anchors.fill: parent
        anchors.margins: 24
        contentWidth: width
        contentHeight: body.implicitHeight + 24
        clip: true
        Column {
            id: body
            width: scroll.width
            spacing: 12
            Text {
                text: "Capturas y sesión"
                color: page.theme.colors.on_surface
                font.pixelSize: 30
                font.weight: Font.Bold
            }
            Text {
                width: parent.width
                text: !page.backend.connected ? "Dconsole no está conectado."
                    : page.backend.isolated ? "Las acciones están desactivadas en la sesión aislada."
                    : page.message || "Controla la grabación y la sesión de juego activa."
                color: page.theme.colors.on_surface_variant
                wrapMode: Text.WordWrap
            }
            Text {
                text: "Grabación y repetición"
                color: page.theme.colors.on_surface
                font.pixelSize: 20
                font.weight: Font.DemiBold
            }
            SettingAction {
                theme: page.theme
                label: page.capture && page.capture.recording ? "Detener grabación" : "Iniciar grabación"
                description: page.capture && page.capture.output_file ? page.capture.output_file : "Usa el destino configurado en Dconsole."
                enabled: page.available && !!page.capture && !page.pending
                onTriggered: page.request(page.capture.recording ? "capture.stop" : "capture.start")
            }
            SettingAction {
                theme: page.theme
                label: page.capture && page.capture.replay_active ? "Detener repetición" : "Iniciar repetición"
                enabled: page.available && !!page.capture && !page.pending
                onTriggered: page.request(page.capture.replay_active ? "capture.replay.stop" : "capture.replay.start")
            }
            SettingAction {
                theme: page.theme
                label: "Guardar repetición"
                enabled: page.available && !!page.capture && !!page.capture.replay_active && !page.pending
                onTriggered: page.request("capture.replay")
            }
            SettingAction {
                theme: page.theme
                label: "Actualizar estado"
                enabled: page.backend.connected && !page.pending
                onTriggered: page.refresh()
            }
            Text {
                text: "Sesión de juego"
                color: page.theme.colors.on_surface
                font.pixelSize: 20
                font.weight: Font.DemiBold
            }
            Text {
                width: parent.width
                text: page.backend.session ? page.backend.session.title : "No hay una sesión de juego activa."
                color: page.theme.colors.on_surface_variant
                wrapMode: Text.WordWrap
            }
            SettingAction {
                theme: page.theme
                visible: !!page.backend.session && !page.confirmStop
                label: "Cerrar juego"
                enabled: page.available && !page.pending
                onTriggered: page.confirmStop = true
            }
            SettingAction {
                theme: page.theme
                visible: !!page.backend.session && page.confirmStop
                label: "Confirmar cierre de la sesión"
                description: "El juego puede perder cambios sin guardar."
                enabled: page.available && !page.pending
                onTriggered: { page.confirmStop = false; page.request("session.stop") }
            }
            SettingAction {
                theme: page.theme
                visible: page.confirmStop
                label: "Cancelar cierre"
                onTriggered: page.confirmStop = false
            }
        }
    }
}
