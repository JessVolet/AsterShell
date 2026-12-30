pragma ComponentBehavior: Bound
import QtQuick

Item {
    id: page
    required property var theme
    required property var backend
    signal navigateRequested(string route)
    property var config: null
    property string requestId: ""
    property string operation: ""
    property string message: ""
    readonly property bool writable: backend.connected && !backend.isolated && !backend.session && !backend.activeGame
    function request(action) {
        if (!backend.connected || requestId) return
        operation = action
        requestId = backend.request(action)
        message = ""
    }
    function refresh() { request("config.get") }
    Component.onCompleted: refresh()
    Connections {
        target: page.backend
        function onConnectedChanged() {
            page.requestId = ""
            page.config = null
            if (page.backend.connected) page.refresh()
        }
        function onResponseReceived(id, action, data, error) {
            if (id !== page.requestId) return
            page.requestId = ""
            page.operation = ""
            if (error) { page.message = "Dconsole no pudo completar la operación. Revisa la conexión y la configuración."; return }
            if (action === "config.get") page.config = data
            else if (action === "steam.sync") page.message = "Sincronización de Steam completada."
            else if (action === "ra.match_roms") page.message = "Búsqueda de coincidencias completada."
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
                text: "Integraciones de juegos"
                color: page.theme.colors.on_surface
                font.pixelSize: 30
                font.weight: Font.Bold
            }
            Text {
                width: parent.width
                text: "Servicios opcionales. La biblioteca local funciona sin estas cuentas."
                color: page.theme.colors.on_surface_variant
                wrapMode: Text.WordWrap
            }
            Text {
                width: parent.width
                visible: !!page.message || !page.backend.connected
                text: page.message || "Dconsole no está conectado."
                color: page.theme.colors.on_surface_variant
                wrapMode: Text.WordWrap
            }
            SettingAction {
                theme: page.theme
                label: "Steam"
                description: page.config && page.config.credentials && page.config.credentials.steam_has_api_key
                    ? "Credenciales configuradas" : "Configurar cuenta y clave"
                onTriggered: page.navigateRequested("dc:credentials")
            }
            SettingAction {
                theme: page.theme
                label: "Sincronizar Steam"
                description: "Consulta la biblioteca de Steam mediante Dconsole."
                enabled: page.writable && !page.requestId
                onTriggered: page.request("steam.sync")
            }
            SettingAction {
                theme: page.theme
                label: "RetroAchievements"
                description: page.config && page.config.credentials && !!page.config.credentials.ra_has_api_key
                    ? "Credenciales configuradas" : "Configurar usuario y clave"
                onTriggered: page.navigateRequested("dc:credentials")
            }
            SettingAction {
                theme: page.theme
                label: "Buscar logros para ROM"
                description: "Dconsole consulta coincidencias de las ROM con RetroAchievements."
                enabled: page.writable && !page.requestId && !!page.config && !!page.config.credentials && !!page.config.credentials.ra_has_api_key
                onTriggered: page.request("ra.match_roms")
            }
            SettingAction {
                theme: page.theme
                label: "Discord"
                description: page.config && page.config.discord && page.config.discord.enabled
                    ? "Presencia habilitada" : "Configurar presencia"
                onTriggered: page.navigateRequested("dc:discord")
            }
            SettingAction {
                theme: page.theme
                label: "Actividad compartida"
                description: "Preferencias de publicación multimedia."
                onTriggered: page.navigateRequested("dc:social")
            }
            SettingAction {
                theme: page.theme
                label: "Actualizar estado"
                enabled: page.backend.connected && !page.requestId
                onTriggered: page.refresh()
            }
        }
    }
}
