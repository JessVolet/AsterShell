pragma ComponentBehavior: Bound
import QtQuick

Column {
    id: page
    required property var theme
    required property var backend
    property var profiles: []
    property bool editing: false
    property string base: ""
    property string name: ""
    property var draft: null
    property string pending: ""
    property string message: ""
    readonly property bool allowed: backend.connected && !backend.isolated && !backend.session && !backend.activeGame
    readonly property bool validName: !!name.trim() && name === name.trim() && name !== "." && name !== ".."
        && !/[\\/]/.test(name) && !profiles.some(function(p) { return p.id === name })
    signal textEntryRequested(var field, string value, bool secret)
    signal saved()
    spacing: 10
    function inspect(id) {
        if (!allowed || pending) return
        base = id
        draft = null
        pending = backend.request("profile.inspect", {profile:id})
    }
    function save() {
        if (!allowed || !validName || !draft || pending) return
        const data = Object.assign({}, draft, {name:name})
        pending = backend.request("profile.save", {profile_data:data, override:false})
    }
    function close() {
        editing = false; draft = null; name = ""; base = ""; pending = ""
    }
    Connections {
        target: page.backend
        function onResponseReceived(id, action, data, error) {
            if (id !== page.pending) return
            page.pending = ""
            if (error) { page.message = error; return }
            if (action === "profile.inspect") {
                page.draft = data && data.profile ? data.profile : null
                page.message = page.draft ? "" : "Dconsole no devolvió un perfil válido."
            } else if (action === "profile.save") {
                page.close()
                page.message = "Perfil creado."
                page.saved()
            }
        }
        function onConnectedChanged() {
            if (!page.backend.connected) { page.pending = ""; page.draft = null }
        }
    }
    SettingAction {
        theme: page.theme
        visible: !page.editing
        label: "Crear perfil personalizado"
        description: "Copia un perfil existente como punto de partida."
        enabled: page.allowed && page.profiles.length > 0
        onTriggered: { page.editing = true; page.message = "" }
    }
    Text {
        width: parent.width
        visible: !!page.message
        text: page.message
        color: page.theme.colors.on_surface_variant
        wrapMode: Text.WordWrap
    }
    Column {
        width: parent.width
        visible: page.editing
        spacing: 8
        SettingAction {
            theme: page.theme
            label: "Nombre del perfil"
            description: page.name || "Escribe un nombre nuevo."
            onTriggered: page.textEntryRequested(nameField, page.name, false)
        }
        TextInput {
            id: nameField
            visible: false
            text: page.name
            onTextChanged: page.name = text
            function applyVirtualText(value) { text = value }
        }
        Text {
            text: "Perfil de origen"
            color: page.theme.colors.on_surface
            font.pixelSize: 18
        }
        Repeater {
            model: page.profiles
            delegate: SettingAction {
                required property var modelData
                theme: page.theme
                label: modelData.label
                checked: page.base === modelData.id
                enabled: page.allowed && !page.pending
                onTriggered: page.inspect(modelData.id)
            }
        }
        Text {
            width: parent.width
            visible: !!page.draft
            text: page.draft ? "Destino: " + (page.draft.target || "Sin destino")
                + " · " + (page.draft.buttons || []).length + " botones · " + (page.draft.axes || []).length + " ejes" : ""
            color: page.theme.colors.on_surface_variant
            wrapMode: Text.WordWrap
        }
        SettingAction {
            theme: page.theme
            label: "Guardar perfil nuevo"
            enabled: page.allowed && page.validName && !!page.draft && !page.pending
            onTriggered: page.save()
        }
        SettingAction {
            theme: page.theme
            label: "Cancelar creación"
            enabled: !page.pending
            onTriggered: page.close()
        }
    }
}
