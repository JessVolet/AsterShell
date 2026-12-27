pragma ComponentBehavior: Bound
import QtQuick
import "../components" as Controls

Item {
    id: page
    anchors.fill: parent
    required property var theme
    required property var backend
    required property string section
    signal backRequested()
    signal textEntryRequested(var field, string value, bool secret)

    property var view: null
    property var draft: ({})
    property string requestId: ""
    property string operation: ""
    property string message: ""
    property bool failed: false
    property string provider: "steam"
    readonly property bool busy: requestId !== ""
    readonly property bool editable: section !== "hooks" && section !== "credentials"
    readonly property bool hasUnsaved: section === "credentials"
        ? !!credentialKey.text || !!credentialName.text
        : !!view && editable && fields.some(function(field) {
            return getPath(draft,field[0]) !== display(field,getPath(view[section],field[0]))
        })
    readonly property var schemas: ({
        gamepad: [
            ["rescan_interval_ms","Intervalo de búsqueda (ms)","int",1],
            ["guide_debounce_ms","Espera de Guide (ms)","int",0],
            ["auto_sleep_minutes","Reposo automático (min)","int",0],
            ["telemetry_poll_sec","Telemetría (s)","int",1],
            ["overlay_toggle_cmd","Comando del overlay","text"],
            ["mouse_sensitivity","Sensibilidad del ratón","number",0.001],
            ["trigger_press_threshold","Umbral de pulsación","number",0.001,1],
            ["trigger_release_threshold","Umbral de liberación","number",0,1],
            ["rumble_strong","Vibración fuerte","int",0,65535],
            ["rumble_weak","Vibración débil","int",0,65535],
            ["rumble_duration_ms","Duración de vibración (ms)","int",1]
        ],
        capture: [
            ["output_dir","Carpeta de vídeos","text"],
            ["screenshot_dir","Carpeta de capturas","text"],
            ["screenshot_mode","Modo de captura","choice",["full","window","all","output"]],
            ["screenshot_output","Salida de captura","text"],
            ["mode","Modo de grabación","text"],
            ["quality","Calidad","text"],
            ["fps","Fotogramas por segundo","int",1],
            ["codec","Códec","text"],
            ["audio","Fuente de audio","text"],
            ["replay_sec","Duración de repetición (s)","int",1]
        ],
        ambient: [
            ["idle_timeout_secs","Tiempo de inactividad (s)","int",0,86400],
            ["trigger_during_game","Permitir durante juegos","bool"]
        ],
        supervisor: [["game_mode_pause","Pausar tareas durante juegos","bool"]],
        library: [
            ["history_path","Ruta del historial","text"],
            ["retroarch_cmd","Comando de RetroArch","text"],
            ["state_dir","Carpeta de estados","text"],
            ["rom_dirs","Carpetas de ROM · JSON","array"],
            ["core_overrides","Asignaciones de núcleos · JSON","object"]
        ],
        discord: [["enabled","Presencia de Discord","bool"],["client_id","ID de aplicación","text"]],
        social: [
            ["now_playing.enabled","Compartir reproducción","bool"],
            ["now_playing.allowed_platforms","Plataformas permitidas · lista separada por comas","list"],
            ["now_playing.youtube_music_only","Solo YouTube Music","bool"],
            ["now_playing.allow_unknown_platform","Permitir plataformas desconocidas","bool"],
            ["now_playing.ignored_players","Reproductores ignorados · lista separada por comas","list"]
        ]
    })
    readonly property var fields: schemas[section] || []
    function getPath(obj, key) {
        const parts = key.split(".")
        let value = obj
        for (const part of parts) value = value == null ? undefined : value[part]
        return value
    }
    function putPath(obj, key, value) {
        const parts = key.split(".")
        if (parts.length === 1) obj[key] = value
        else {
            const child = Object.assign({},obj[parts[0]] || {})
            child[parts[1]] = value
            obj[parts[0]] = child
        }
    }
    function display(field, value) {
        if (field[2] === "array") return JSON.stringify(value || [])
        if (field[2] === "object") return JSON.stringify(value || {})
        if (field[2] === "list") return (value || []).join(", ")
        return value == null ? "" : String(value)
    }
    function loadDraft() {
        let next = {}
        for (const field of fields)
            putPath(next,field[0],display(field,getPath(view ? view[section] : null,field[0])))
        draft = next
    }
    function update(key,value) {
        const next = Object.assign({},draft)
        putPath(next,key,value)
        draft = next
    }
    function fetch() {
        if (!backend.connected) { message="Conecta Dconsole para ver los ajustes."; failed=true; return }
        operation="get"
        requestId=backend.request("config.get")
        if (!requestId) operation=""
    }
    function save() {
        if (busy || !view || !editable || !backend.connected) return
        let patch = {}
        for (const field of fields) {
            const key=field[0], kind=field[2], raw=getPath(draft,key)
            let value=raw
            if (kind === "int" || kind === "number") {
                value=Number(raw)
                if (String(raw).trim() === "" || !isFinite(value) || (kind === "int" && !Number.isInteger(value)) ||
                    value < field[3] || (field.length > 4 && value > field[4]))
                    return invalid(field[1] + " tiene un valor inválido.")
            } else if (kind === "array" || kind === "object") {
                try { value=JSON.parse(raw) } catch (e) { return invalid(field[1] + " contiene JSON inválido.") }
                if (kind === "array" ? !Array.isArray(value) : !value || Array.isArray(value) || typeof value !== "object")
                    return invalid(field[1] + " tiene un formato inválido.")
            } else if (kind === "list") {
                value=String(raw).split(",").map(function(s) { return s.trim() }).filter(function(s) { return s !== "" })
            }
            putPath(patch,key,value)
        }
        if (section === "gamepad" && patch.trigger_release_threshold > patch.trigger_press_threshold)
            return invalid("El umbral de liberación debe ser menor o igual al de pulsación.")
        if (section === "capture" && (!patch.output_dir.trim() || !patch.screenshot_dir.trim() ||
                !patch.mode.trim() || !patch.quality.trim() || !patch.codec.trim() || !patch.audio.trim()))
            return invalid("Completa los campos obligatorios de captura.")
        if (section === "discord" && patch.enabled && (!/^\d+$/.test(patch.client_id) || /^0+$/.test(patch.client_id)))
            return invalid("Introduce un ID de aplicación válido.")
        if (section === "social" && patch.now_playing.allowed_platforms.some(function(p) {
                return ["spotify","youtube","soundcloud"].indexOf(p) < 0
            })) return invalid("Las plataformas admitidas son spotify, youtube y soundcloud.")
        // Send only edited fields so other changes made while this page was open survive.
        let changes = {}
        for (const field of fields) {
            const key=field[0]
            if (getPath(draft,key) !== display(field,getPath(view[section],key)))
                putPath(changes,key,getPath(patch,key))
        }
        if (!Object.keys(changes).length) {
            message="No hay cambios pendientes."; failed=false
            return
        }
        const payload={}
        payload[section]=changes
        message=""; failed=false; operation="set"
        requestId=backend.request("config.set",{config:payload})
        if (!requestId) { operation=""; invalid("Dconsole no está conectado.") }
    }
    function invalid(text) { message=text; failed=true }
    function clearCredentials() {
        credentialKey.text=""
        credentialName.text=""
    }
    function selectProvider(next) {
        clearCredentials()
        provider=next
        message=""; failed=false
    }
    function configureProvider() {
        if (busy || !backend.connected) return
        const key=credentialKey.text.trim()
        const name=credentialName.text.trim()
        if (!key || (provider !== "sgdb" && !name))
            return invalid("Completa el identificador y la clave requeridos.")
        const fields={api_key:key}
        if (provider === "steam") fields.steam_id=name
        if (provider === "ra") fields.username=name
        operation="configure"
        requestId=backend.request(provider + ".configure",fields)
        clearCredentials()
        message=""; failed=false
        if (!requestId) { operation=""; invalid("Dconsole no está conectado.") }
    }
    function reveal(item) {
        if (!item) return
        const pos=item.mapToItem(body,0,0)
        const top=pos.y, bottom=top+item.height
        if (top < scroll.contentY) scroll.contentY=Math.max(0,top-8)
        else if (bottom > scroll.contentY+scroll.height)
            scroll.contentY=Math.min(Math.max(0,scroll.contentHeight-scroll.height),bottom-scroll.height+8)
    }
    onSectionChanged: { clearCredentials(); loadDraft(); message=""; failed=false }
    onVisibleChanged: if (!visible) clearCredentials()
    Component.onCompleted: fetch()
    Connections {
        target: page.backend
        function onResponseReceived(id,action,data,error) {
            if (id !== page.requestId) return
            const op=page.operation
            page.requestId=""; page.operation=""
            if (error) {
                page.invalid(op === "configure" ? "No se pudieron guardar las credenciales. Comprueba los datos y la conexión." : error)
                return
            }
            if (op === "configure") {
                page.message="Credenciales guardadas."
                page.failed=false
                page.operation="credentialsRefresh"
                page.requestId=page.backend.request("config.get")
                if (!page.requestId) page.operation=""
                return
            }
            page.view=data
            page.loadDraft()
            page.failed=false
            page.message=op === "set" ? "Ajustes guardados." :
                op === "credentialsRefresh" ? "Credenciales guardadas." : ""
        }
        function onConnectedChanged() {
            if (page.backend.connected) page.fetch()
            else {
                page.requestId=""; page.operation=""; page.view=null; page.loadDraft()
                page.clearCredentials()
                page.invalid("Dconsole no está conectado.")
            }
        }
    }

    Controls.ActionChip {
        id: back
        x: 24; y: 20
        theme: page.theme; label: "Volver"
        onTriggered: page.backRequested()
    }
    Text {
        x: back.x+back.width+16; anchors.verticalCenter: back.verticalCenter
        text: "Dconsole · " + page.section
        font.pixelSize: 26; font.weight: Font.DemiBold; color: page.theme.colors.on_surface
    }
    Flickable {
        id: scroll
        x: 24; y: 84; width: Math.max(0,parent.width-48); height: Math.max(0,parent.height-100)
        contentWidth: width; contentHeight: body.implicitHeight+16
        clip: true; boundsBehavior: Flickable.StopAtBounds
        Column {
            id: body
            width: scroll.width; spacing: 12
            Text {
                width: parent.width
                visible: !!page.message
                text: page.message; wrapMode: Text.WordWrap
                color: page.failed ? (page.theme.colors.error || page.theme.colors.on_surface) : page.theme.colors.on_surface_variant
            }
            Text {
                width: parent.width
                visible: !!page.view && !!page.view.restart_required
                text: "Reinicio de Dconsole pendiente · " + ((page.view && page.view.restart_fields) || []).join(", ")
                wrapMode: Text.WordWrap; color: page.theme.colors.on_surface_variant
            }
            Repeater {
                model: page.view && page.editable ? page.fields : []
                delegate: Column {
                    id: row
                    required property var modelData
                    readonly property string key: modelData[0]
                    readonly property string kind: modelData[2]
                    width: body.width; spacing: 4
                    Text {
                        width: parent.width; text: row.modelData[1]
                        color: page.theme.colors.on_surface_variant; font.pixelSize: 15
                        wrapMode: Text.WordWrap
                    }
                    Controls.ActionChip {
                        visible: row.kind === "bool" || row.kind === "choice"
                        theme: page.theme
                        enabled: !page.busy
                        checked: row.kind === "bool" && page.getPath(page.draft,row.key) === true
                        label: row.kind === "bool" ? (checked ? "Activado" : "Desactivado") :
                            String(page.getPath(page.draft,row.key)) + "  ›"
                        onTriggered: {
                            if (row.kind === "bool") page.update(row.key,!checked)
                            else {
                                const options=row.modelData[3]
                                const index=options.indexOf(page.getPath(page.draft,row.key))
                                page.update(row.key,options[(index+1)%options.length])
                            }
                        }
                        onActiveFocusChanged: if (activeFocus) page.reveal(this)
                    }
                    Rectangle {
                        visible: row.kind !== "bool" && row.kind !== "choice"
                        width: parent.width; height: 44; radius: 12
                        color: page.theme.colors.surface_container_high
                        border.width: input.activeFocus ? 2 : 0; border.color: page.theme.colors.primary
                        TextInput {
                            id: input
                            anchors.fill: parent; anchors.margins: 10
                            readonly property bool gamepadFocusable: true
                            function gamepadActivate() { page.textEntryRequested(input,text,false) }
                            function applyVirtualText(value) { page.update(row.key,value) }
                            activeFocusOnTab: true
                            enabled: !page.busy
                            text: String(page.getPath(page.draft,row.key) ?? "")
                            color: page.theme.colors.on_surface; font.pixelSize: 16; clip: true
                            onTextEdited: page.update(row.key,text)
                            onActiveFocusChanged: if (activeFocus) page.reveal(parent)
                        }
                    }
                }
            }
            Repeater {
                model: page.view && page.section === "hooks" ? (page.view.hooks || []) : []
                delegate: Text {
                    required property var modelData
                    width: body.width
                    text: modelData.name + " · " + modelData.interval_sec + " s · " +
                          modelData.argv_count + " argumentos" + (modelData.heavy ? " · pesada" : "")
                    color: page.theme.colors.on_surface; wrapMode: Text.WordWrap
                }
            }
            Text {
                visible: !!page.view && page.section === "hooks" && !(page.view.hooks || []).length
                text: "No hay hooks configurados."; color: page.theme.colors.on_surface_variant
            }
            Text {
                visible: !!page.view && page.section === "credentials"
                width: parent.width; wrapMode: Text.WordWrap
                text: {
                    const c=page.view && page.view.credentials || {}
                    return "Steam · " + (c.steam_has_api_key ? "Clave configurada" : "Sin clave") +
                        "\nRetroAchievements · " + (c.ra_has_api_key ? "Clave configurada" : "Sin clave") +
                        "\nSteamGridDB · " + (c.sgdb_has_api_key ? "Clave configurada" : "Sin clave")
                }
                color: page.theme.colors.on_surface
            }
            Column {
                visible: page.section === "credentials"
                width: parent.width; spacing: 10
                Row {
                    spacing: 8
                    Repeater {
                        model: [{id:"steam",label:"Steam"},{id:"ra",label:"RetroAchievements"},{id:"sgdb",label:"SteamGridDB"}]
                        delegate: Controls.ActionChip {
                            required property var modelData
                            theme: page.theme
                            label: modelData.label
                            checked: page.provider === modelData.id
                            enabled: !page.busy
                            onTriggered: page.selectProvider(modelData.id)
                        }
                    }
                }
                Text {
                    visible: page.provider !== "sgdb"
                    text: page.provider === "steam" ? "Steam ID" : "Usuario de RetroAchievements"
                    color: page.theme.colors.on_surface_variant
                }
                Rectangle {
                    visible: page.provider !== "sgdb"
                    width: parent.width; height: 44; radius: 12
                    color: page.theme.colors.surface_container_high
                    border.width: credentialName.activeFocus ? 2 : 0
                    border.color: page.theme.colors.primary
                    TextInput {
                        id: credentialName
                        anchors.fill: parent; anchors.margins: 10
                        readonly property bool gamepadFocusable: page.provider !== "sgdb"
                        function gamepadActivate() { page.textEntryRequested(credentialName,text,false) }
                        function applyVirtualText(value) { text=value }
                        activeFocusOnTab: true
                        enabled: !page.busy
                        color: page.theme.colors.on_surface
                        font.pixelSize: 16
                        clip: true
                    }
                }
                Text { text: "Clave API"; color: page.theme.colors.on_surface_variant }
                Rectangle {
                    width: parent.width; height: 44; radius: 12
                    color: page.theme.colors.surface_container_high
                    border.width: credentialKey.activeFocus ? 2 : 0
                    border.color: page.theme.colors.primary
                    TextInput {
                        id: credentialKey
                        anchors.fill: parent; anchors.margins: 10
                        readonly property bool gamepadFocusable: true
                        function gamepadActivate() { page.textEntryRequested(credentialKey,text,true) }
                        function applyVirtualText(value) { text=value }
                        activeFocusOnTab: true
                        enabled: !page.busy
                        echoMode: TextInput.Password
                        inputMethodHints: Qt.ImhSensitiveData | Qt.ImhNoPredictiveText | Qt.ImhHiddenText
                        color: page.theme.colors.on_surface
                        font.pixelSize: 16
                        clip: true
                    }
                }
                Text {
                    width: parent.width; wrapMode: Text.WordWrap
                    text: "Dconsole valida y guarda la clave en su configuración."
                    color: page.theme.colors.on_surface_variant
                }
                Controls.ActionChip {
                    theme: page.theme; label: "Validar y guardar"; checked: true
                    enabled: page.backend.connected && !page.busy
                    onTriggered: page.configureProvider()
                }
            }
            Controls.ActionChip {
                theme: page.theme
                label: page.editable && page.view ? "Guardar cambios" : "Actualizar"
                enabled: !page.busy
                checked: page.editable && !!page.view
                onTriggered: { if (page.editable && page.view) page.save(); else page.fetch() }
            }
        }
    }
}
