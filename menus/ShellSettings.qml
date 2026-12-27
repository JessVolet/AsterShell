pragma ComponentBehavior: Bound
import QtQuick
import "../components"

Item {
    id: page
    required property var sleepLock
    required property var theme
    required property var preferences
    required property var framePreferences
    required property string section
    property bool fullscreen: false
    property int effectiveScale: 100
    signal commandRequested(string command, var value)
    signal navigateRequested(string section)
    signal textEntryRequested(var field, string value, bool secret)
    Flickable {
        id: scroll
        anchors.fill: parent
        contentWidth: width; contentHeight: body.implicitHeight+24
        clip: true; boundsBehavior: Flickable.StopAtBounds
        Column {
            id: body
            width: scroll.width; spacing: 12
            Text {
                width: parent.width
                text: page.section==="appearance" ? "Apariencia" :
                      page.section==="display" ? "Pantalla e interfaz" :
                      page.section==="controls" ? "Controles" : "Biblioteca"
                color: page.theme.colors.on_surface; font.pixelSize: 30; font.weight: Font.Bold
            }
            Column {
                width: parent.width; spacing: 10; visible: page.section==="appearance"
                Text {
                    width: parent.width; text: "Tema"
                    color: page.theme.colors.on_surface_variant; font.pixelSize: 16
                }
                Flow {
                    width: parent.width; spacing: 8
                    Repeater {
                        model: [{id:"amoled",label:"AMOLED"},{id:"dark",label:"Oscuro"},{id:"light",label:"Claro"}]
                        delegate: ActionChip {
                            required property var modelData
                            theme: page.theme; label: modelData.label
                            checked: page.theme.appearance===modelData.id
                            onTriggered: page.commandRequested("mode",modelData.id)
                        }
                    }
                }
                Flow {
                    width: parent.width; spacing: 8
                    Repeater {
                        model: page.theme.presets
                        delegate: ActionChip {
                            required property var modelData
                            theme: page.theme; label: modelData.label
                            checked: page.preferences.themeSeed===modelData.seed && !page.preferences.useWallpaperColors
                            onTriggered: page.commandRequested("theme",modelData.seed)
                        }
                    }
                }
                SettingAction {
                    theme: page.theme; label: "Elegir wallpaper"; description: "Imagen de fondo de la shell"
                    onTriggered: page.commandRequested("wallpaper",null)
                }
                SettingAction {
                    theme: page.theme; label: "Colores del wallpaper"; trailing: page.preferences.useWallpaperColors ? "Sí" : "No"
                    enabled: !!page.preferences.backgroundUrl
                    onTriggered: page.commandRequested("wallpaperColors",!page.preferences.useWallpaperColors)
                }
                SettingAction {
                    theme: page.theme; label: "Quitar wallpaper"; enabled: !!page.preferences.backgroundUrl
                    onTriggered: page.commandRequested("clearWallpaper",null)
                }
                SettingAction {
                    theme: page.theme; label: "Fondo del juego enfocado"
                    description: "Cambia el wallpaper al seleccionar un juego en Inicio"
                    trailing: page.preferences.focusWallpaper ? "Sí" : "No"
                    onTriggered: page.preferences.focusWallpaper=!page.preferences.focusWallpaper
                }

            }
            Column {
                width: parent.width; spacing: 10; visible: page.section==="display"
                Text {
                    width: parent.width; wrapMode: Text.WordWrap
                    text: "Escala automática según la resolución. Ajusta el tamaño adicional para tu pantalla."
                    color: page.theme.colors.on_surface_variant; font.pixelSize: 16
                }
                Text {
                    text: "Escala efectiva: " + page.effectiveScale + "%"
                    color: page.theme.colors.primary; font.pixelSize: 16; font.weight: Font.DemiBold
                }
                NumberControl {
                    theme: page.theme; label: "Escala %"; value: page.preferences.uiScalePercent
                    minimum: 80; maximum: 140; step: 5
                    onValueRequested: function(value) { page.preferences.uiScalePercent=value }
                }
                SettingAction {
                    theme: page.theme; label: "Pantalla completa"
                    trailing: page.fullscreen ? "Sí" : "No"
                    onTriggered: page.commandRequested("fullscreen",null)
                }
                SettingAction {
                    theme: page.theme; label: "Animaciones reducidas"
                    description: "Reduce el movimiento de las transiciones."
                    trailing: page.preferences.reduceMotion ? "Sí" : "No"
                    onTriggered: page.preferences.reduceMotion=!page.preferences.reduceMotion
                }
                SettingAction {
                    theme: page.theme; label: "Frame e isla"; description: "Muescas, vidrio y duración del movimiento"
                    onTriggered: page.commandRequested("frame",null)
                }
                SettingAction {
                    theme: page.theme; label: "Editar inicio"; description: "Distribución de widgets"
                    onTriggered: page.commandRequested("home",null)
                }
            }
            Column {
                width: parent.width; spacing: 10; visible: page.section==="controls"
                Text {
                    width: parent.width; wrapMode: Text.WordWrap
                    text: "A confirma, B vuelve y la cruceta mueve el foco. Los mismos controles funcionan con flechas y Enter."
                    color: page.theme.colors.on_surface_variant; font.pixelSize: 16
                }
                SettingAction {
                    theme: page.theme; label: "Desbloqueo por deslizamiento"
                    checked: page.preferences.unlockMode==="swipe"; trailing: checked ? "✓" : ""
                    onTriggered: page.preferences.unlockMode="swipe"
                }
                SettingAction {
                    theme: page.theme; label: "Desbloqueo por botones"
                    checked: page.preferences.unlockMode==="buttons"; trailing: checked ? "✓" : ""
                    onTriggered: page.preferences.unlockMode="buttons"
                }
                SettingAction {
                    theme: page.theme; label: "Bloquear sesión"
                    description: "Abrir el bloqueo real con autenticación del sistema"
                    enabled: page.sleepLock.connected
                    onTriggered: page.commandRequested("lockSession",null)
                }
                SettingAction {
                    theme: page.theme; label: "Bloquear al suspender"
                    description: page.sleepLock.inhibited ? "Protección de suspensión activa"
                        : page.sleepLock.sleepAvailable ? "Usar logind para bloquear antes de suspender"
                        : "Requiere logind y python-dbus-next"
                    checked: page.preferences.lockOnSleep
                    trailing: checked ? "Sí" : "No"
                    enabled: page.sleepLock.connected && (page.sleepLock.sleepAvailable || checked)
                    onTriggered: page.preferences.lockOnSleep=!page.preferences.lockOnSleep
                }
                SettingAction {
                    theme: page.theme; label: "Vista de bloqueo"; description: "Previsualizar el diseño"
                    onTriggered: page.commandRequested("lock",null)
                }
                SettingAction {
                    theme: page.theme; label: "Mando en Dconsole"; description: "Sensibilidad, vibración y suspensión"
                    onTriggered: page.navigateRequested("dc:gamepad")
                }
            }
            Column {
                width: parent.width; spacing: 10; visible: page.section==="library"
                SettingAction {
                    theme: page.theme; label: "Arte de la biblioteca"
                    description: "Iconos, banners, fondos y escalado global"
                    onTriggered: page.commandRequested("libraryAssets",null)
                }
                SettingAction {
                    theme: page.theme; label: "Fuentes de Dconsole"
                    description: "Carpetas ROM, emuladores y rutas"
                    onTriggered: page.navigateRequested("dc:library")
                }
                SettingAction {
                    theme: page.theme; label: "Abrir biblioteca"
                    onTriggered: page.commandRequested("library",null)
                }
            }
        }
    }
}
