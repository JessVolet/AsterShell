pragma ComponentBehavior: Bound
import QtQuick
import "../../Widgets" as Controls

Item {
    id: page
    anchors.fill: parent

    required property var theme
    required property var backend
    property bool showBack: true
    property bool reduceMotion: page.theme && page.theme.reduceMotion === true

    signal backRequested()
    signal textEntryRequested(var field, string value, bool secret)

    property var savedEntries: []
    property int draftRevision: 0
    property var rowErrors: ({})
    property bool loaded: false
    property string requestId: ""
    property string operation: ""
    property string message: ""
    property bool failed: false

    readonly property bool connected: !!backend && backend.connected
    readonly property bool busy: requestId !== ""
    readonly property bool hasUnsaved: {
        void draftRevision
        if (!loaded) return false
        return snapshotSignature(savedEntries) !== snapshotSignature(currentDraftPayloads())
    }

    ListModel {
        id: entriesModel
    }

    function parseExtensions(raw) {
        const text = String(raw || "")
        if (!text.trim()) return []
        return text.split(",").map(function(part) {
            return part.trim()
        }).filter(function(part) {
            return part !== ""
        })
    }

    function normalizeEntry(raw) {
        const item = raw && typeof raw === "object" ? raw : {}
        const exts = Array.isArray(item.extensions)
            ? item.extensions.map(function(ext) { return String(ext || "").trim() }).filter(function(ext) { return ext !== "" })
            : parseExtensions(item.extensions)
        return {
            path: String(item.path || "").trim(),
            console: String(item.console || "").trim(),
            extensions: exts,
            launch_cmd: String(item.launch_cmd || "").trim()
        }
    }

    function currentDraftPayloads() {
        const result = []
        for (let i = 0; i < entriesModel.count; i++) {
            const row = entriesModel.get(i)
            result.push({
                path: String(row.path || "").trim(),
                console: String(row.consoleName || "").trim(),
                extensions: parseExtensions(row.extensions),
                launch_cmd: String(row.launchCmd || "").trim()
            })
        }
        return result
    }

    function snapshotSignature(entries) {
        return JSON.stringify((entries || []).map(normalizeEntry))
    }

    function loadDraftFrom(entries) {
        entriesModel.clear()
        const list = Array.isArray(entries) ? entries : []
        for (let i = 0; i < list.length; i++) {
            const item = normalizeEntry(list[i])
            entriesModel.append({
                path: item.path,
                consoleName: item.console,
                extensions: item.extensions.join(", "),
                launchCmd: item.launch_cmd
            })
        }
        rowErrors = ({})
        draftRevision++
    }

    function addEntry() {
        if (busy || !loaded || !connected) return
        entriesModel.append({
            path: "",
            consoleName: "",
            extensions: "",
            launchCmd: ""
        })
        message = ""
        failed = false
        draftRevision++
        Qt.callLater(function() {
            const item = entryRepeater.itemAt(entriesModel.count - 1)
            if (item) page.reveal(item)
        })
    }

    function removeEntry(index) {
        if (busy || !loaded || index < 0 || index >= entriesModel.count) return
        entriesModel.remove(index, 1)
        const nextErrors = ({})
        for (const key in rowErrors) {
            const idx = Number(key)
            if (idx < index) nextErrors[idx] = rowErrors[key]
            else if (idx > index) nextErrors[idx - 1] = rowErrors[key]
        }
        rowErrors = nextErrors
        message = ""
        failed = false
        draftRevision++
    }

    function updateField(index, role, value) {
        if (index < 0 || index >= entriesModel.count) return
        const text = String(value || "")
        if (entriesModel.get(index)[role] === text) return
        entriesModel.setProperty(index, role, text)
        if (rowErrors[index]) {
            const nextErrors = Object.assign({}, rowErrors)
            delete nextErrors[index]
            rowErrors = nextErrors
        }
        if (failed) {
            message = ""
            failed = false
        }
        draftRevision++
    }

    function validateDraft() {
        const payloads = currentDraftPayloads()
        const errors = ({})
        const seenPaths = ({})
        let firstMessage = ""
        const extPattern = /^\.?[A-Za-z0-9][A-Za-z0-9._-]*$/

        for (let i = 0; i < payloads.length; i++) {
            const entry = payloads[i]
            const problems = []

            if (!entry.path) {
                problems.push("La ruta de la carpeta es obligatoria.")
            } else if (entry.path.indexOf("\u0000") >= 0) {
                problems.push("La ruta contiene caracteres no válidos.")
            } else if (entry.path !== "~" && !entry.path.startsWith("/") && !entry.path.startsWith("~/")) {
                problems.push("Usa una ruta absoluta (/...) o que empiece por ~/.")
            } else if (seenPaths[entry.path] !== undefined) {
                problems.push("Esta ruta está duplicada en la lista.")
            } else {
                seenPaths[entry.path] = i
            }

            if (entry.extensions.length > 0) {
                const seenExts = ({})
                for (let j = 0; j < entry.extensions.length; j++) {
                    const ext = entry.extensions[j]
                    const normalizedExt = (ext.startsWith(".") ? ext : "." + ext).toLowerCase()
                    if (!extPattern.test(ext)) {
                        problems.push("Extensión no válida: " + ext)
                        break
                    }
                    if (seenExts[normalizedExt]) {
                        problems.push("Extensión duplicada: " + ext)
                        break
                    }
                    seenExts[normalizedExt] = true
                }
            }

            if (problems.length > 0) {
                const text = problems.join(" ")
                errors[i] = text
                if (!firstMessage) firstMessage = "Carpeta " + (i + 1) + ": " + text
            }
        }

        return {
            ok: !firstMessage,
            message: firstMessage,
            errors: errors,
            payload: payloads
        }
    }

    function rowErrorText(index) {
        void draftRevision
        return rowErrors[index] || ""
    }

    function fetch() {
        if (!connected) {
            message = "Conecta Dconsole para ver las fuentes de ROM."
            failed = true
            return
        }
        if (busy || hasUnsaved) return
        operation = "get"
        message = ""
        failed = false
        requestId = backend.request("library.get_rom_dirs")
        if (!requestId) {
            operation = ""
            message = "Dconsole no está conectado."
            failed = true
        }
    }

    function syncLibrary() {
        if (!connected || busy || hasUnsaved || !loaded) return
        operation = "sync"
        message = "Buscando juegos en las fuentes ROM…"
        failed = false
        requestId = backend.request("library.sync", { sources: ["emu"] })
        if (!requestId) {
            operation = ""
            message = "Dconsole no está conectado."
            failed = true
        }
    }

    function save() {
        if (busy || !loaded || !connected) return
        const check = validateDraft()
        rowErrors = check.errors
        if (!check.ok) {
            message = check.message
            failed = true
            return
        }
        if (!hasUnsaved) {
            message = "No hay cambios pendientes."
            failed = false
            return
        }
        operation = "set"
        message = ""
        failed = false
        requestId = backend.request("library.set_rom_dirs", { rom_dirs: check.payload })
        if (!requestId) {
            operation = ""
            message = "Dconsole no está conectado."
            failed = true
        }
    }

    function discard() {
        if (busy || !loaded) return
        loadDraftFrom(savedEntries)
        message = "Cambios descartados."
        failed = false
    }

    function reveal(item) {
        if (!item) return
        const pos = item.mapToItem(body, 0, 0)
        const top = pos.y
        const bottom = top + item.height
        if (top < scroll.contentY) {
            scroll.contentY = Math.max(0, top - 8)
        } else if (bottom > scroll.contentY + scroll.height) {
            scroll.contentY = Math.min(Math.max(0, scroll.contentHeight - scroll.height), bottom - scroll.height + 8)
        }
    }

    Component.onCompleted: fetch()

    Connections {
        target: page.backend

        function onResponseReceived(id, action, data, error) {
            if (id !== page.requestId) return
            const op = page.operation
            page.requestId = ""
            page.operation = ""

            if (error) {
                page.message = String(error)
                page.failed = true
                return
            }

            if (op === "sync") {
                page.failed = false
                page.backend.refreshCatalog()
                page.message = "Biblioteca sincronizada · " + Number(data && data.upserted || 0) + " juegos actualizados."
                return
            }

            const normalized = (Array.isArray(data) ? data : []).map(page.normalizeEntry)
            page.savedEntries = normalized
            page.loaded = true
            page.loadDraftFrom(normalized)
            page.failed = false
            page.message = op === "set" ? "Rutas de ROM guardadas." : ""
        }

        function onConnectedChanged() {
            if (page.backend.connected) {
                if (!page.hasUnsaved) page.fetch()
            } else {
                page.requestId = ""
                page.operation = ""
                page.failed = true
                page.message = "Dconsole no está conectado."
            }
        }
    }

    Controls.ActionChip {
        id: backButton
        visible: page.showBack
        x: 24
        y: 20
        theme: page.theme
        label: "Volver"
        onTriggered: page.backRequested()
    }

    Text {
        x: page.showBack ? backButton.x + backButton.width + 16 : 24
        y: 26
        width: Math.max(0, page.width - x - 24)
        text: "Fuentes de ROM"
        font.pixelSize: 26
        font.weight: Font.DemiBold
        color: page.theme.colors.on_surface
        elide: Text.ElideRight
    }

    SettingsFlickable {
        id: scroll
        reduceMotion: page.reduceMotion
        x: 24
        y: 84
        width: Math.max(0, parent.width - 48)
        height: Math.max(0, parent.height - 100)
        contentWidth: width
        contentHeight: body.implicitHeight + 20
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        Column {
            id: body
            width: scroll.width
            spacing: 14

            Text {
                width: parent.width
                wrapMode: Text.WordWrap
                text: "Configura las carpetas que Dconsole escanea para tu biblioteca de emuladores. Deja consola, extensiones o comando vacíos para usar la detección automática."
                color: page.theme.colors.on_surface_variant
                font.pixelSize: 15
            }

            Rectangle {
                visible: !!page.message
                width: parent.width
                implicitHeight: statusText.implicitHeight + 20
                radius: 14
                color: page.failed
                    ? (page.theme.colors.error_container || page.theme.colors.surface_container_high)
                    : page.theme.colors.surface_container_high

                Text {
                    id: statusText
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.margins: 12
                    text: page.message
                    wrapMode: Text.WordWrap
                    font.pixelSize: 14
                    color: page.failed
                        ? (page.theme.colors.on_error_container || page.theme.colors.error || page.theme.colors.on_surface)
                        : page.theme.colors.on_surface
                }
            }

            Rectangle {
                visible: !page.loaded && !page.busy && !page.connected
                width: parent.width
                implicitHeight: offlineColumn.implicitHeight + 28
                radius: 16
                color: page.theme.colors.surface_container_high

                Column {
                    id: offlineColumn
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.margins: 16
                    spacing: 8

                    Text {
                        width: parent.width
                        text: "Dconsole no está conectado"
                        color: page.theme.colors.on_surface
                        font.pixelSize: 16
                        font.weight: Font.DemiBold
                    }
                    Text {
                        width: parent.width
                        wrapMode: Text.WordWrap
                        text: "No se pueden leer ni guardar las fuentes de ROM hasta restablecer la conexión IPC."
                        color: page.theme.colors.on_surface_variant
                        font.pixelSize: 14
                    }
                }
            }

            Text {
                visible: page.busy && !page.loaded
                width: parent.width
                text: "Cargando fuentes de ROM…"
                color: page.theme.colors.on_surface_variant
                font.pixelSize: 15
            }

            Rectangle {
                visible: page.loaded && entriesModel.count === 0
                width: parent.width
                implicitHeight: emptyColumn.implicitHeight + 28
                radius: 16
                color: page.theme.colors.surface_container_high

                Column {
                    id: emptyColumn
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.margins: 16
                    spacing: 8

                    Text {
                        width: parent.width
                        text: "No hay carpetas de ROM configuradas"
                        color: page.theme.colors.on_surface
                        font.pixelSize: 16
                        font.weight: Font.DemiBold
                    }
                    Text {
                        width: parent.width
                        wrapMode: Text.WordWrap
                        text: "Añade una carpeta para registrar ROMs locales en la biblioteca de Dconsole."
                        color: page.theme.colors.on_surface_variant
                        font.pixelSize: 14
                    }
                }
            }

            Repeater {
                id: entryRepeater
                model: entriesModel

                delegate: Rectangle {
                    id: row
                    required property int index
                    required property string path
                    required property string consoleName
                    required property string extensions
                    required property string launchCmd

                    readonly property string errorText: page.rowErrorText(row.index)

                    width: body.width
                    implicitHeight: cardColumn.implicitHeight + 28
                    radius: 16
                    color: page.theme.colors.surface_container_high
                    border.width: row.errorText ? 1 : 0
                    border.color: page.theme.colors.error || page.theme.colors.primary

                    Column {
                        id: cardColumn
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.margins: 14
                        spacing: 10

                        Item {
                            width: parent.width
                            height: Math.max(headerTitle.implicitHeight, removeChip.implicitHeight)

                            Text {
                                id: headerTitle
                                anchors.left: parent.left
                                anchors.right: removeChip.left
                                anchors.rightMargin: 12
                                anchors.verticalCenter: parent.verticalCenter
                                text: "Carpeta " + (row.index + 1) + (row.consoleName.trim() ? " · " + row.consoleName.trim() : " · Autodetección")
                                color: page.theme.colors.on_surface
                                font.pixelSize: 17
                                font.weight: Font.DemiBold
                                elide: Text.ElideRight
                            }

                            Controls.ActionChip {
                                id: removeChip
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                theme: page.theme
                                label: "Quitar"
                                enabled: !page.busy && page.loaded
                                onTriggered: page.removeEntry(row.index)
                                onActiveFocusChanged: if (activeFocus) page.reveal(row)
                            }
                        }

                        Column {
                            width: parent.width
                            spacing: 4

                            Text {
                                width: parent.width
                                text: "Ruta de la carpeta (obligatoria)"
                                color: page.theme.colors.on_surface_variant
                                font.pixelSize: 14
                                wrapMode: Text.WordWrap
                            }
                            Rectangle {
                                width: parent.width
                                height: 44
                                radius: 12
                                color: page.theme.colors.surface_container_highest
                                border.width: pathInput.activeFocus ? 2 : 0
                                border.color: page.theme.colors.primary

                                TextInput {
                                    id: pathInput
                                    anchors.fill: parent
                                    anchors.margins: 10
                                    readonly property bool gamepadFocusable: enabled
                                    function gamepadActivate() { page.textEntryRequested(pathInput, text, false) }
                                    function applyVirtualText(value) { page.updateField(row.index, "path", value) }
                                    activeFocusOnTab: true
                                    enabled: !page.busy && page.loaded && page.connected
                                    color: page.theme.colors.on_surface
                                    font.pixelSize: 15
                                    clip: true
                                    Accessible.name: "Ruta de la carpeta " + (row.index + 1)
                                    Component.onCompleted: text = row.path
                                    Connections {
                                        target: row
                                        function onPathChanged() {
                                            if (pathInput.text !== row.path) pathInput.text = row.path
                                        }
                                    }
                                    onTextEdited: page.updateField(row.index, "path", text)
                                    onActiveFocusChanged: if (activeFocus) page.reveal(parent)
                                }
                            }
                        }

                        Column {
                            width: parent.width
                            spacing: 4

                            Text {
                                width: parent.width
                                text: "Consola (opcional)"
                                color: page.theme.colors.on_surface_variant
                                font.pixelSize: 14
                                wrapMode: Text.WordWrap
                            }
                            Rectangle {
                                width: parent.width
                                height: 44
                                radius: 12
                                color: page.theme.colors.surface_container_highest
                                border.width: consoleInput.activeFocus ? 2 : 0
                                border.color: page.theme.colors.primary

                                TextInput {
                                    id: consoleInput
                                    anchors.fill: parent
                                    anchors.margins: 10
                                    readonly property bool gamepadFocusable: enabled
                                    function gamepadActivate() { page.textEntryRequested(consoleInput, text, false) }
                                    function applyVirtualText(value) { page.updateField(row.index, "consoleName", value) }
                                    activeFocusOnTab: true
                                    enabled: !page.busy && page.loaded && page.connected
                                    color: page.theme.colors.on_surface
                                    font.pixelSize: 15
                                    clip: true
                                    Accessible.name: "Consola de la carpeta " + (row.index + 1)
                                    Component.onCompleted: text = row.consoleName
                                    Connections {
                                        target: row
                                        function onConsoleNameChanged() {
                                            if (consoleInput.text !== row.consoleName) consoleInput.text = row.consoleName
                                        }
                                    }
                                    onTextEdited: page.updateField(row.index, "consoleName", text)
                                    onActiveFocusChanged: if (activeFocus) page.reveal(parent)
                                }
                            }
                        }

                        Column {
                            width: parent.width
                            spacing: 4

                            Text {
                                width: parent.width
                                text: "Extensiones (opcional, separadas por comas)"
                                color: page.theme.colors.on_surface_variant
                                font.pixelSize: 14
                                wrapMode: Text.WordWrap
                            }
                            Rectangle {
                                width: parent.width
                                height: 44
                                radius: 12
                                color: page.theme.colors.surface_container_highest
                                border.width: extInput.activeFocus ? 2 : 0
                                border.color: page.theme.colors.primary

                                TextInput {
                                    id: extInput
                                    anchors.fill: parent
                                    anchors.margins: 10
                                    readonly property bool gamepadFocusable: enabled
                                    function gamepadActivate() { page.textEntryRequested(extInput, text, false) }
                                    function applyVirtualText(value) { page.updateField(row.index, "extensions", value) }
                                    activeFocusOnTab: true
                                    enabled: !page.busy && page.loaded && page.connected
                                    color: page.theme.colors.on_surface
                                    font.pixelSize: 15
                                    clip: true
                                    Accessible.name: "Extensiones de la carpeta " + (row.index + 1)
                                    Component.onCompleted: text = row.extensions
                                    Connections {
                                        target: row
                                        function onExtensionsChanged() {
                                            if (extInput.text !== row.extensions) extInput.text = row.extensions
                                        }
                                    }
                                    onTextEdited: page.updateField(row.index, "extensions", text)
                                    onActiveFocusChanged: if (activeFocus) page.reveal(parent)
                                }
                            }
                        }

                        Column {
                            width: parent.width
                            spacing: 4

                            Text {
                                width: parent.width
                                text: "Comando de lanzamiento (opcional)"
                                color: page.theme.colors.on_surface_variant
                                font.pixelSize: 14
                                wrapMode: Text.WordWrap
                            }
                            Rectangle {
                                width: parent.width
                                height: 44
                                radius: 12
                                color: page.theme.colors.surface_container_highest
                                border.width: cmdInput.activeFocus ? 2 : 0
                                border.color: page.theme.colors.primary

                                TextInput {
                                    id: cmdInput
                                    anchors.fill: parent
                                    anchors.margins: 10
                                    readonly property bool gamepadFocusable: enabled
                                    function gamepadActivate() { page.textEntryRequested(cmdInput, text, false) }
                                    function applyVirtualText(value) { page.updateField(row.index, "launchCmd", value) }
                                    activeFocusOnTab: true
                                    enabled: !page.busy && page.loaded && page.connected
                                    color: page.theme.colors.on_surface
                                    font.pixelSize: 15
                                    clip: true
                                    Accessible.name: "Comando de lanzamiento de la carpeta " + (row.index + 1)
                                    Component.onCompleted: text = row.launchCmd
                                    Connections {
                                        target: row
                                        function onLaunchCmdChanged() {
                                            if (cmdInput.text !== row.launchCmd) cmdInput.text = row.launchCmd
                                        }
                                    }
                                    onTextEdited: page.updateField(row.index, "launchCmd", text)
                                    onActiveFocusChanged: if (activeFocus) page.reveal(parent)
                                }
                            }
                        }

                        Text {
                            visible: !!row.errorText
                            width: parent.width
                            text: row.errorText
                            wrapMode: Text.WordWrap
                            font.pixelSize: 13
                            color: page.theme.colors.error || page.theme.colors.on_surface
                        }
                    }
                }
            }

            Flow {
                width: parent.width
                spacing: 8

                Controls.ActionChip {
                    theme: page.theme
                    label: "Añadir carpeta"
                    enabled: page.connected && page.loaded && !page.busy
                    onTriggered: page.addEntry()
                    onActiveFocusChanged: if (activeFocus) page.reveal(this)
                }

                Controls.ActionChip {
                    theme: page.theme
                    label: "Guardar cambios"
                    checked: page.hasUnsaved
                    enabled: page.connected && page.loaded && !page.busy && page.hasUnsaved
                    onTriggered: page.save()
                    onActiveFocusChanged: if (activeFocus) page.reveal(this)
                }

                Controls.ActionChip {
                    theme: page.theme
                    label: "Descartar cambios"
                    enabled: page.loaded && !page.busy && page.hasUnsaved
                    onTriggered: page.discard()
                    onActiveFocusChanged: if (activeFocus) page.reveal(this)
                }

                Controls.ActionChip {
                    theme: page.theme
                    label: "Actualizar"
                    enabled: page.connected && !page.busy && !page.hasUnsaved
                    onTriggered: page.fetch()
                    onActiveFocusChanged: if (activeFocus) page.reveal(this)
                }

                Controls.ActionChip {
                    theme: page.theme
                    label: "Buscar juegos ROM"
                    enabled: page.connected && page.loaded && !page.busy && !page.hasUnsaved
                    onTriggered: page.syncLibrary()
                    onActiveFocusChanged: if (activeFocus) page.reveal(this)
                }
            }
        }
    }
}
