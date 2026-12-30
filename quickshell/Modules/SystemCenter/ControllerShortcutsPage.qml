pragma ComponentBehavior: Bound
import QtQuick

Item {
    id: page
    required property var theme
    required property var backend
    property var rules: []
    property string requestId: ""
    property string selectedButton: ""
    property string selectedAction: ""
    property string message: ""
    readonly property bool writable: backend.connected && !backend.isolated && !backend.session && !backend.activeGame
    readonly property var buttons: ["BTN_SOUTH","BTN_EAST","BTN_NORTH","BTN_WEST","BTN_TL","BTN_TR","BTN_SELECT","BTN_START"]
    readonly property var labels: ["A / Sur","B / Este","Y / Norte","X / Oeste","Hombro izquierdo","Hombro derecho","Select","Start"]
    readonly property var actions: [
        {id:"overlay.notifications", label:"Abrir notificaciones"},
        {id:"capture.screenshot", label:"Captura de pantalla"},
        {id:"capture.start", label:"Iniciar grabación"},
        {id:"capture.stop", label:"Detener grabación"},
        {id:"capture.replay", label:"Guardar repetición"},
        {id:"capture.replay.start", label:"Iniciar repetición"},
        {id:"capture.replay.stop", label:"Detener repetición"},
        {id:"controller.power_off", label:"Apagar mando"},
        {id:"input.release", label:"Liberar entrada"}
    ]
    function actionLabel(id) {
        const found = actions.find(a => a.id === id)
        return found ? found.label : "Sin asignar"
    }
    function current(button) {
        const found = rules.find(r => r.button === button)
        return found ? found.action : ""
    }
    function refresh() {
        if (backend.connected && !requestId) requestId = backend.request("list_shortcuts")
    }
    function save() {
        if (!writable || requestId || !selectedButton || !selectedAction) return
        requestId = backend.request("set_shortcut", {button:selectedButton, shortcut_action:selectedAction})
    }
    Component.onCompleted: refresh()
    Connections {
        target: page.backend
        function onConnectedChanged() {
            page.requestId = ""
            page.rules = []
            if (page.backend.connected) page.refresh()
        }
        function onResponseReceived(id, action, data, error) {
            if (id !== page.requestId) return
            page.requestId = ""
            if (error) { page.message = String(error); return }
            if (action === "list_shortcuts") {
                page.rules = data && Array.isArray(data.shortcuts) ? data.shortcuts : []
            } else if (action === "set_shortcut") {
                page.message = "Atajo guardado."
                page.selectedButton = ""
                page.selectedAction = ""
                page.refresh()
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
            spacing: 12
            Text {
                width: parent.width
                text: "Atajos del mando"
                color: page.theme.colors.on_surface
                font.pixelSize: 28
                font.weight: Font.DemiBold
            }
            Text {
                width: parent.width
                text: "Mantén pulsado el botón guía y el botón asignado. El servicio Dconsole ejecuta las acciones del sistema."
                color: page.theme.colors.on_surface_variant
                wrapMode: Text.WordWrap
            }
            Text {
                width: parent.width
                visible: !page.writable || !!page.message
                text: page.message || (!page.backend.connected ? "Dconsole no está conectado." : "Disponible fuera de una sesión de juego y de la sesión aislada.")
                color: page.theme.colors.on_surface_variant
                wrapMode: Text.WordWrap
            }
            Repeater {
                model: page.buttons
                delegate: SettingAction {
                    required property string modelData
                    required property int index
                    theme: page.theme
                    label: page.labels[index]
                    description: "Guía + " + page.actionLabel(page.current(modelData))
                    checked: page.selectedButton === modelData
                    enabled: page.writable && !page.requestId
                    onTriggered: {
                        page.selectedButton = modelData
                        page.selectedAction = page.current(modelData)
                        page.message = ""
                    }
                }
            }
            Column {
                width: parent.width
                spacing: 8
                visible: !!page.selectedButton
                Text {
                    text: "Acción para " + page.selectedButton
                    color: page.theme.colors.on_surface
                    font.pixelSize: 20
                }
                Repeater {
                    model: page.actions
                    delegate: SettingAction {
                        required property var modelData
                        theme: page.theme
                        label: modelData.label
                        checked: page.selectedAction === modelData.id
                        trailing: checked ? "✓" : ""
                        onTriggered: page.selectedAction = modelData.id
                    }
                }
                SettingAction {
                    theme: page.theme
                    label: "Guardar atajo"
                    enabled: page.writable && !!page.selectedAction && !page.requestId
                    onTriggered: page.save()
                }
                SettingAction {
                    theme: page.theme
                    label: "Cancelar"
                    onTriggered: { page.selectedButton = ""; page.selectedAction = "" }
                }
            }
        }
    }
}
