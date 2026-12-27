pragma ComponentBehavior: Bound
import QtQuick
import "../SystemCenter"
import QtQuick.Dialogs as Dialogs
import "../../Widgets"
import "../../Services/GamepadFocus.js" as Pad
import "../../Services/NavigationMotion.js" as Motion

// Library operations live outside the canvas browser, in a reusable shell panel.
Item {
    id: manager
    required property var theme
    required property var backend
    property bool reduceMotion: false
    property int motionMs: 250
    signal closeRequested()
    property string page: "add"
    property string operation: ""
    property string operationId: ""
    property string dirsRequest: ""
    property var romDirs: []
    property bool dirsLoaded: false
    property string result: ""
    property bool failed: false
    property string scrapeSource: ""
    property int scrapeLimit: 50
    property string sgdbRequest: ""
    property string sgdbState: "unknown"
    readonly property bool busy: operationId !== ""
    readonly property bool ready: backend.connected && !busy
    onVisibleChanged: if (visible) entrance.restart()
    ParallelAnimation {
        id: entrance
        NumberAnimation { target: panel; property: "opacity"; from: 0.55; to: 1; duration: Motion.duration("fade",manager.motionMs,manager.reduceMotion) }
        NumberAnimation { target: panelShift; property: "y"; from: manager.reduceMotion ? 0 : 12; to: 0; duration: Motion.duration("page",manager.motionMs,manager.reduceMotion); easing.type: Easing.OutCubic }
    }

    function start(mode) {
        if (!busy) {
            page=mode === "scrape" ? "scrape" : "add"
            result=""; failed=false
            if (page === "scrape") checkSgdb()
        }
        focusContent()
    }
    function focusContent() {
        Qt.callLater(function() {
            if (!manager.visible) return
            const items=Pad.targets(manager).filter(function(item) { return item !== closeButton })
            Pad.focus(items[0] || closeButton)
        })
    }
    function go(next) {
        if (busy) return
        page=next; result=""; failed=false
        if (next === "rom") {
            romPath.text=""; consoleField.text=""; extensions.text=""; launchCommand.text=""
            dirsLoaded=false; romDirs=[]
            dirsRequest=backend.request("library.get_rom_dirs")
            if (!dirsRequest) { failed=true; result="Conecta Dconsole para consultar las carpetas." }
        }
        if (next === "custom") { gameTitle.text=""; platformField.text=""; launchUri.text="" }
        if (next === "scrape" || next === "steamgrid") checkSgdb()
        if (next === "steamgrid") sgdbKey.text=""
        scrollArea.contentY=0
        focusContent()
    }
    function back() {
        if (page === "steamgrid" && !busy) { sgdbKey.text=""; go("scrape") }
        else if (page !== "add" && page !== "scrape" && !busy) go("add")
        else closeRequested()
    }
    function checkSgdb() {
        sgdbState="unknown"
        sgdbRequest=backend.connected ? backend.request("sgdb.status") : ""
    }
    function configureSgdb() {
        const key=sgdbKey.text.trim()
        if (!key) { failed=true; result="Introduce una clave de SteamGridDB."; return }
        if (!ready) return
        run("sgdb.configure",{api_key:key})
        sgdbKey.text=""
    }
    function gamepadPress(code) {
        if (code === "BTN_EAST") { back(); return }
        const directions={BTN_DPAD_LEFT:[-1,0],BTN_DPAD_RIGHT:[1,0],BTN_DPAD_UP:[0,-1],BTN_DPAD_DOWN:[0,1]}
        if (directions[code]) Pad.move(manager,directions[code][0],directions[code][1])
        else if (code === "BTN_SOUTH") Pad.activate(manager)
    }
    function run(action, fields) {
        if (!ready) return
        result=""; failed=false
        operation=action
        scrollArea.contentY=0
        operationId=backend.request(action,fields || {})
        if (!operationId) { operation=""; failed=true; result="Dconsole no está conectado." }
    }
    function addRom() {
        const path=romPath.text.trim().replace(/\/+$/,"")
        if (!path || !path.startsWith("/")) { failed=true; result="Selecciona una ruta absoluta."; return }
        if (!dirsLoaded) { failed=true; result="No se pudieron cargar las carpetas existentes."; return }
        if (romDirs.some(function(d) { return String(d.path || "").replace(/\/+$/,"") === path })) {
            failed=true; result="Esta carpeta ya está configurada."; return
        }
        const dir={path:path,console:consoleField.text.trim(),
            extensions:extensions.text.split(",").map(function(s) { return s.trim() }).filter(function(s) { return !!s }),
            launch_cmd:launchCommand.text.trim()}
        run("library.set_rom_dirs",{rom_dirs:romDirs.concat([dir])})
    }
    function addCustom() {
        if (!gameTitle.text.trim() || !launchUri.text.trim()) {
            failed=true; result="Escribe un título y una ruta o URI de lanzamiento."; return
        }
        run("library.add_custom",{title:gameTitle.text.trim(),platform:platformField.text.trim() || "pc",
            launch_uri:launchUri.text.trim()})
    }
    function report(action, data) {
        const d=data || {}
        if (action === "sgdb.configure") return "SteamGridDB configurado en Dconsole."
        if (action === "library.sync") return "Biblioteca sincronizada · " + (d.upserted || 0) + " juegos actualizados."
        if (action === "library.add_custom") return "Juego añadido a la biblioteca."
        if (action === "library.enrich_artwork") return "Procesados " + (d.processed || 0) +
            " · Portadas " + (d.updated_covers || 0) + " · Banners " + (d.updated_heroes || 0) +
            " · Omitidos " + (d.skipped || 0) + " · Errores " + (d.errors || 0)
        if (action === "ra.match_roms") return "ROMs revisadas " + (d.scanned || 0) +
            " · Asociadas " + (d.matched || 0) + " · Sin coincidencia " + (d.unmatched || 0)
        return "Operación completada."
    }
    Connections {
        target: manager.backend
        function onResponseReceived(id, action, data, error) {
            if (id === manager.sgdbRequest && id !== "") {
                manager.sgdbRequest=""
                manager.sgdbState=error ? "unavailable" : data && data.configured ? "configured" : "missing"
                return
            }
            if (id === manager.dirsRequest && id !== "") {
                manager.dirsRequest=""
                manager.dirsLoaded=!error
                manager.romDirs=Array.isArray(data) ? data : []
                if (error) { manager.failed=true; manager.result=error }
            }
            if (!manager.operationId || id !== manager.operationId) return
            manager.operationId=""; manager.operation=""
            if (error) {
                manager.failed=true
                manager.result=error === "Tiempo de espera agotado"
                    ? error + ". Comprueba el estado en Dconsole antes de reintentar." : error
                scrollArea.contentY=0
                return
            }
            if (action === "library.set_rom_dirs") {
                manager.dirsLoaded=false
                manager.run("library.sync",{sources:["emu"]})
                return
            }
            manager.failed=false; manager.result=manager.report(action,data)
            if (action === "sgdb.configure") {
                manager.sgdbState=data && data.configured ? "configured" : "unknown"
                return
            }
            scrollArea.contentY=0
            manager.backend.refreshCatalog()
            if (action === "library.add_custom") {
                gameTitle.text=""; platformField.text=""; launchUri.text=""
            }
        }
        function onConnectedChanged() {
            if (!manager.backend.connected) {
                manager.sgdbRequest=""
                manager.sgdbState="unknown"
            } else if (manager.visible && (manager.page === "scrape" || manager.page === "steamgrid")) {
                manager.checkSgdb()
            }
            if (!manager.backend.connected && manager.busy) {
                manager.operationId=""; manager.operation=""; manager.failed=true
                manager.result="Se perdió la conexión. Comprueba el estado en Dconsole antes de reintentar."
            }
        }
    }
    Dialogs.FolderDialog {
        id: folderPicker
        title: "Elegir carpeta de ROMs"
        onAccepted: {
            const value=selectedFolder.toString()
            romPath.text=value.startsWith("file://") ? decodeURIComponent(value.slice(7)) : value
        }
    }
    Keys.onPressed: function(event) {
        if (event.key === Qt.Key_Escape) { back(); event.accepted=true }
        else if (event.key === Qt.Key_Left || event.key === Qt.Key_Right ||
                 event.key === Qt.Key_Up || event.key === Qt.Key_Down) {
            Pad.move(manager,event.key === Qt.Key_Left ? -1 : event.key === Qt.Key_Right ? 1 : 0,
                event.key === Qt.Key_Up ? -1 : event.key === Qt.Key_Down ? 1 : 0)
            event.accepted=true
        }
    }
    Rectangle {
        anchors.fill: parent
        color: Qt.alpha(manager.theme.colors.scrim,0.40)
        MouseArea { anchors.fill: parent; onClicked: manager.closeRequested() }
    }
    Rectangle {
        id: panel
        transform: Translate { id: panelShift; y: 0 }
        anchors.centerIn: parent
        width: Math.min(700,Math.max(240,parent.width-48))
        height: Math.min(670,Math.max(180,parent.height-48),Math.max(220,content.implicitHeight+106))
        radius: manager.theme.tokens.shape.large
        color: manager.theme.colors.surface
        border.color: manager.theme.colors.outline_variant
        MouseArea { anchors.fill: parent }
        Text {
            x: 24; y: 20
            width: parent.width-150
            text: manager.page === "steamgrid" ? "SteamGridDB" :
                  manager.page === "scrape" ? "Scrapear biblioteca" :
                  manager.page === "rom" ? "Carpeta de ROMs" :
                  manager.page === "custom" ? "Añadir juego" : "Añadir biblioteca"
            color: manager.theme.colors.on_surface
            font.pixelSize: 27; font.weight: Font.Bold; elide: Text.ElideRight
        }
        ActionChip {
            id: closeButton
            anchors.right: parent.right; anchors.top: parent.top
            anchors.rightMargin: 18; anchors.topMargin: 14
            theme: manager.theme; label: manager.page === "rom" || manager.page === "custom" || manager.page === "steamgrid" ? "Volver" : "Cerrar"
            onTriggered: manager.back()
        }
        Flickable {
            id: scrollArea
            x: 24; y: 76; width: parent.width-48; height: parent.height-94
            contentWidth: width; contentHeight: content.implicitHeight+12
            clip: true; boundsBehavior: Flickable.StopAtBounds
            Column {
                id: content
                width: scrollArea.width; spacing: 14
                Text {
                    width: parent.width
                    visible: !manager.backend.connected
                    text: "Conecta Dconsole para administrar la biblioteca."
                    color: manager.theme.colors.error || manager.theme.colors.on_surface
                    font.pixelSize: 16; wrapMode: Text.WordWrap
                }
                Text {
                    width: parent.width
                    visible: manager.busy || !!manager.result
                    text: manager.busy ? "Procesando con Dconsole…" : manager.result
                    color: manager.failed ? (manager.theme.colors.error || manager.theme.colors.on_surface) : manager.theme.colors.primary
                    font.pixelSize: 16; wrapMode: Text.WordWrap
                }
                Column {
                    width: parent.width; spacing: 12; visible: manager.page === "add"
                    Text {
                        width: parent.width; text: "Elige una fuente para incorporar juegos."
                        color: manager.theme.colors.on_surface_variant; font.pixelSize: 16; wrapMode: Text.WordWrap
                    }
                    ActionChip {
                        width: parent.width; theme: manager.theme; label: "Importar Steam"
                        enabled: manager.ready
                        onTriggered: manager.run("library.sync",{sources:["steam"]})
                    }
                    ActionChip {
                        width: parent.width; theme: manager.theme; label: "Añadir carpeta de ROMs"
                        enabled: manager.ready; onTriggered: manager.go("rom")
                    }
                    ActionChip {
                        width: parent.width; theme: manager.theme; label: "Añadir juego manual"
                        enabled: manager.ready; onTriggered: manager.go("custom")
                    }
                    ActionChip {
                        width: parent.width; theme: manager.theme; label: "Sincronizar fuentes configuradas"
                        enabled: manager.ready; onTriggered: manager.run("library.sync",{})
                    }
                    ActionChip {
                        width: parent.width; theme: manager.theme; label: "Scrapear biblioteca"
                        enabled: manager.ready; onTriggered: manager.go("scrape")
                    }
                }
                Column {
                    width: parent.width; spacing: 12; visible: manager.page === "rom"
                    LabeledField { id: romPath; width: parent.width; theme: manager.theme; label: "Ruta absoluta de la carpeta" }
                    ActionChip { theme: manager.theme; label: "Elegir carpeta"; enabled: !manager.busy; onTriggered: folderPicker.open() }
                    LabeledField { id: consoleField; width: parent.width; theme: manager.theme; label: "Consola (vacío para detectar)" }
                    LabeledField { id: extensions; width: parent.width; theme: manager.theme; label: "Extensiones separadas por comas (opcional)" }
                    LabeledField { id: launchCommand; width: parent.width; theme: manager.theme; label: "Comando del emulador (opcional)" }
                    Text {
                        width: parent.width
                        text: manager.dirsLoaded ? "Carpetas configuradas: " + manager.romDirs.length : "Consultando carpetas…"
                        color: manager.theme.colors.on_surface_variant; font.pixelSize: 14
                    }
                    ActionChip {
                        theme: manager.theme; label: "Guardar e importar"; checked: true
                        enabled: manager.ready && manager.dirsLoaded; onTriggered: manager.addRom()
                    }
                }
                Column {
                    width: parent.width; spacing: 12; visible: manager.page === "custom"
                    LabeledField { id: gameTitle; width: parent.width; theme: manager.theme; label: "Título" }
                    LabeledField { id: platformField; width: parent.width; theme: manager.theme; label: "Plataforma" }
                    LabeledField { id: launchUri; width: parent.width; theme: manager.theme; label: "Ruta o URI de lanzamiento" }
                    ActionChip {
                        theme: manager.theme; label: "Añadir juego"; checked: true
                        enabled: manager.ready; onTriggered: manager.addCustom()
                    }
                }
                Column {
                    width: parent.width; spacing: 12; visible: manager.page === "steamgrid"
                    Text {
                        width: parent.width
                        text: "Dconsole guarda y utiliza la clave para descargar arte. La shell no almacena la clave."
                        color: manager.theme.colors.on_surface_variant; font.pixelSize: 16; wrapMode: Text.WordWrap
                    }
                    LabeledField {
                        id: sgdbKey; width: parent.width; theme: manager.theme
                        label: "Clave API de SteamGridDB"; echoMode: TextInput.Password
                        inputHints: Qt.ImhHiddenText | Qt.ImhSensitiveData | Qt.ImhNoPredictiveText
                    }
                    ActionChip {
                        theme: manager.theme; label: "Validar y guardar en Dconsole"; checked: true
                        enabled: manager.ready; onTriggered: manager.configureSgdb()
                    }
                }
                Column {
                    width: parent.width; spacing: 12; visible: manager.page === "scrape"
                    Text {
                        text: "Arte de biblioteca"
                        color: manager.theme.colors.on_surface; font.pixelSize: 20; font.weight: Font.DemiBold
                    }
                    Text {
                        width: parent.width
                        text: "Descarga portadas y banners que falten. Steam usa su CDN y las demás fuentes pueden requerir una clave de SteamGridDB en Dconsole."
                        color: manager.theme.colors.on_surface_variant; font.pixelSize: 16; wrapMode: Text.WordWrap
                    }
                    Text {
                        width: parent.width
                        text: manager.sgdbState === "configured" ? "SteamGridDB · Clave configurada en Dconsole" :
                              manager.sgdbState === "missing" ? "SteamGridDB · Sin configurar" :
                              manager.sgdbState === "unavailable" ? "SteamGridDB · No disponible" : "SteamGridDB · Consultando estado"
                        color: manager.sgdbState === "configured" ? manager.theme.colors.primary : manager.theme.colors.on_surface_variant
                        font.pixelSize: 16; wrapMode: Text.WordWrap
                    }
                    ActionChip {
                        theme: manager.theme
                        label: manager.sgdbState === "configured" ? "Cambiar clave" : "Configurar SteamGridDB"
                        enabled: manager.ready; onTriggered: manager.go("steamgrid")
                    }
                    Text { text: "Fuente"; color: manager.theme.colors.on_surface_variant; font.pixelSize: 14 }
                    Flow {
                        width: parent.width; spacing: 8
                        Repeater {
                            model: [{id:"",label:"Todas"},{id:"steam",label:"Steam"},{id:"emu",label:"ROMs"},{id:"custom",label:"Manuales"}]
                            delegate: ActionChip {
                                required property var modelData
                                theme: manager.theme; label: modelData.label; checked: manager.scrapeSource === modelData.id
                                onTriggered: manager.scrapeSource=modelData.id
                            }
                        }
                    }
                    Text { text: "Límite por ejecución"; color: manager.theme.colors.on_surface_variant; font.pixelSize: 14 }
                    Row {
                        spacing: 8
                        ActionChip { theme: manager.theme; label: "50 juegos"; checked: manager.scrapeLimit===50; onTriggered: manager.scrapeLimit=50 }
                        ActionChip { theme: manager.theme; label: "200 juegos"; checked: manager.scrapeLimit===200; onTriggered: manager.scrapeLimit=200 }
                    }
                    ActionChip {
                        theme: manager.theme; label: "Descargar arte faltante"; checked: true
                        enabled: manager.ready
                        onTriggered: manager.run("library.enrich_artwork",{source:manager.scrapeSource,limit:manager.scrapeLimit})
                    }
                    Text {
                        text: "RetroAchievements"
                        color: manager.theme.colors.on_surface; font.pixelSize: 20; font.weight: Font.DemiBold
                    }
                    Text {
                        width: parent.width
                        text: "RetroAchievements puede asociar ROMs por su hash y descargar portadas. Requiere la configuración de RetroAchievements en Dconsole."
                        color: manager.theme.colors.on_surface_variant; font.pixelSize: 16; wrapMode: Text.WordWrap
                    }
                    ActionChip {
                        theme: manager.theme; label: "Asociar ROMs con RetroAchievements"
                        enabled: manager.ready; onTriggered: manager.run("ra.match_roms",{})
                    }
                }
            }
        }
    }
}
