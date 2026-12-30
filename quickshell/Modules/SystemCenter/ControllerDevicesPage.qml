pragma ComponentBehavior: Bound
import QtQuick
import "../../Services/Input"

Item {
    id: page
    required property var theme
    required property var backend
    property bool showBack: false
    signal backRequested()
    property var status: null
    property var held: ({})
    property string selectedId: ""
    property string requestId: ""
    property string selectionRequest: ""
    property string errorText: ""
    property var leftStick: ({x:0, y:0})
    property var rightStick: ({x:0, y:0})
    readonly property bool testingAxes: capture.requested
    readonly property var devices: status && status.devices ? status.devices : []
    readonly property var selected: devices.find(d => d.device_id === selectedId) || null

    function clearInput() { held = ({}) }
    function refresh() {
        if (!backend.connected) return
        requestId = backend.request("status")
    }
    function testDevice(id) {
        if (!backend.connected || !id || selectionRequest) return
        if (backend.isolated) {
            errorText = "La selección de mando está desactivada en la sesión aislada."
            return
        }
        if (backend.session || backend.activeGame) {
            errorText = "Termina la sesión de juego antes de cambiar el mando activo."
            return
        }
        selectionRequest = backend.request("select_device", {device_id:id})
    }
    function applyStatus(value) {
        if (!value) return
        status = value
        errorText = value.error || ""
        if (selectedId !== (value.device_id || "") || !devices.some(d => d.device_id === selectedId)) {
            selectedId = value.device_id || (devices.length ? devices[0].device_id : "") || ""
            clearInput()
        }
        if (!value.connected) clearInput()
    }
    onVisibleChanged: {
        if (visible) refresh()
        else { clearInput(); requestId = ""; capture.stop() }
    }
    ControllerTestCapture {
        id: capture
        backend: page.backend
        onAcknowledgedChanged: {
            if (!acknowledged) {
                page.leftStick = ({x:0, y:0})
                page.rightStick = ({x:0, y:0})
            }
        }
    }
    Component.onCompleted: if (visible) refresh()
    Connections {
        target: page.backend
        function onConnectedChanged() {
            page.clearInput()
            page.status = null
            page.selectedId = ""
            page.errorText = ""
            page.selectionRequest = ""
            if (page.visible && page.backend.connected) page.refresh()
        }
        function onResponseReceived(id, action, data, error) {
            if (id === page.selectionRequest && action === "select_device") {
                page.selectionRequest = ""
                if (error) page.errorText = error
                else { page.clearInput(); page.selectedId = ""; page.refresh() }
                return
            }
            if (id !== page.requestId || action !== "status") return
            page.requestId = ""
            if (error) { page.errorText = error; return }
            page.applyStatus(data)
        }
        function onEventReceived(topic, payload) {
            if (page.visible && capture.acknowledged && topic === "controller.input" &&
                    payload && payload.type === "axis" && payload.device_id === page.selectedId) {
                const position = {x:Math.max(-1,Math.min(1,Number(payload.x) || 0)),
                                  y:Math.max(-1,Math.min(1,Number(payload.y) || 0))}
                if (payload.stick === "left") page.leftStick = position
                else if (payload.stick === "right") page.rightStick = position
                return
            }
            if (!page.visible || !payload) return
            if (topic === "controller.status") page.applyStatus(payload)
            if (topic !== "controller.input" || payload.type !== "button" ||
                    !page.selectedId || payload.device_id !== page.selectedId) return
            const next = Object.assign({}, page.held)
            if (payload.pressed) next[payload.code] = true
            else delete next[payload.code]
            page.held = next
        }
    }

    Flickable {
        anchors.fill: parent
        clip: true
        contentWidth: width
        contentHeight: body.implicitHeight + 32
        boundsBehavior: Flickable.StopAtBounds
        Column {
            id: body
            x: 24; y: 20
            width: parent.width - 48
            spacing: 12
            Text {
                text: "Mandos"
                color: page.theme.colors.on_surface
                font.pixelSize: 28
                font.weight: Font.DemiBold
            }
            Text {
                width: parent.width
                wrapMode: Text.WordWrap
                text: !page.backend.connected ? "Dconsole no está conectado." :
                    page.errorText ? page.errorText :
                    !page.status ? "Consultando mandos…" :
                    !page.devices.length ? "No hay mandos conectados." :
                    "Selecciona un mando para activarlo en Dconsole y probar sus botones."
                color: page.theme.colors.on_surface_variant
                font.pixelSize: 16
            }
            Repeater {
                model: page.devices
                delegate: Rectangle {
                    id: deviceRow
                    required property var modelData
                    width: body.width
                    height: 64
                    radius: 18
                    color: page.selectedId === modelData.device_id ?
                        page.theme.colors.primary_container : page.theme.colors.surface_container_high
                    readonly property bool gamepadFocusable: true
                    function gamepadActivate() { page.testDevice(modelData.device_id) }
                    border.width: activeFocus ? 2 : 0
                    border.color: page.theme.colors.primary
                    Text {
                        anchors.left: parent.left
                        anchors.leftMargin: 16
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - 32
                        text: deviceRow.modelData.alias || deviceRow.modelData.name || "Mando"
                        color: page.selectedId === deviceRow.modelData.device_id ?
                            page.theme.colors.on_primary_container : page.theme.colors.on_surface
                        font.pixelSize: 18
                        elide: Text.ElideRight
                    }
                    MouseArea { anchors.fill: parent; onClicked: deviceRow.gamepadActivate() }
                }
            }
            Text {
                visible: !!page.selected
                width: parent.width
                wrapMode: Text.WordWrap
                text: "Prueba de botones · " + (Object.keys(page.held).join(", ") || "Sin pulsaciones")
                color: page.theme.colors.on_surface
                font.pixelSize: 17
            }
            Flow {
                visible: !!page.selected
                width: parent.width
                spacing: 8
                Repeater {
                    model: ["BTN_SOUTH", "BTN_EAST", "BTN_WEST", "BTN_NORTH",
                            "BTN_DPAD_UP", "BTN_DPAD_DOWN", "BTN_DPAD_LEFT", "BTN_DPAD_RIGHT",
                            "BTN_TL", "BTN_TR", "BTN_SELECT", "BTN_START"]
                    delegate: Rectangle {
                        id: buttonState
                        required property string modelData
                        readonly property bool down: !!page.held[modelData]
                        width: 112; height: 38; radius: 12
                        color: down ? page.theme.colors.primary_container : page.theme.colors.surface_container_high
                        Text {
                            anchors.centerIn: parent
                            text: buttonState.modelData.replace("BTN_", "")
                            color: buttonState.down ? page.theme.colors.on_primary_container : page.theme.colors.on_surface
                            font.pixelSize: 12
                        }
                    }
                }
            }
            Text {
                visible: !!page.selected
                width: parent.width
                wrapMode: Text.WordWrap
                text: "La prueba observa eventos disponibles. Los ejes requieren captura del mando."
                color: page.theme.colors.on_surface_variant
                font.pixelSize: 14
            }
            Text {
                visible: !!page.selected
                width: parent.width
                wrapMode: Text.WordWrap
                text: capture.acknowledged
                    ? "Prueba activa · la captura se libera automáticamente a los 20 segundos."
                    : "La prueba de ejes captura temporalmente el mando. Cierra los juegos antes de iniciarla."
                color: page.theme.colors.on_surface_variant
                font.pixelSize: 15
            }
            Row {
                visible: !!page.selected && capture.acknowledged
                spacing: 16
                Repeater {
                    model: ["left", "right"]
                    delegate: Rectangle {
                        id: stick
                        required property string modelData
                        readonly property var position: modelData === "left" ? page.leftStick : page.rightStick
                        width: 96; height: 96; radius: 48
                        color: page.theme.colors.surface_container_high
                        border.color: page.theme.colors.outline_variant
                        Rectangle {
                            width: 16; height: 16; radius: 8
                            x: (stick.width-width)/2 * (1 + stick.position.x)
                            y: (stick.height-height)/2 * (1 + stick.position.y)
                            color: page.theme.colors.primary
                        }
                    }
                }
            }
            SettingAction {
                visible: !!page.selected
                theme: page.theme
                label: capture.requested ? "Detener prueba de ejes" : "Probar ejes durante 20 segundos"
                description: capture.errorText || (capture.allowed ? "Captura temporal de Dconsole." : "Disponible cuando no hay juego activo y Dconsole está conectado.")
                enabled: capture.requested || capture.allowed
                onTriggered: { if (capture.requested) capture.stop(); else capture.start() }
            }
        }
    }
}
