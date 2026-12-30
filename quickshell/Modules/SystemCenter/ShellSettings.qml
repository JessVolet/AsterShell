pragma ComponentBehavior: Bound
import QtQuick
import "../../Widgets"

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
    SettingsFlickable {
        id: scroll
        reduceMotion: page.preferences.reduceMotion
        anchors.fill: parent; anchors.margins: 24
        contentWidth: width; contentHeight: body.implicitHeight+24
        clip: true; boundsBehavior: Flickable.StopAtBounds
        Column {
            id: body
            width: scroll.width; spacing: 12
            Text {
                width: parent.width
                text: page.section==="appearance" ? "Apariencia" :
                      page.section==="display" ? "Pantalla e interfaz" :
                      page.section==="datetime" ? "Fecha y hora" :
                      page.section==="security" ? "Seguridad y cuenta" :
                      page.section==="controls" ? "Controles" : "Biblioteca"
                color: page.theme.colors.on_surface; font.pixelSize: 30; font.weight: Font.Bold
            }
            Column {
                width: parent.width; spacing: 12; visible: page.section==="datetime"
                Text {
                    width: parent.width
                    text: Qt.locale("es_ES").toString(new Date(), "dddd d MMMM yyyy")
                    color: page.theme.colors.on_surface_variant
                    font.pixelSize: 18
                }
                AsterSegmentedControl {
                    theme: page.theme
                    options: [{id:"24",label:"24 horas"},{id:"12",label:"12 horas"}]
                    value: page.preferences.clockTwelveHour ? "12" : "24"
                    onSelected: function(value) { page.preferences.clockTwelveHour = value === "12" }
                }
                SettingToggle {
                    theme: page.theme; label: "Mostrar segundos"
                    description: "Incluir segundos en el reloj de la shell"
                    checked: page.preferences.clockSeconds
                    onToggled: function(value) { page.preferences.clockSeconds = value }
                }
                TimezoneSettings {
                    width: parent.width
                    theme: page.theme
                    onTextEntryRequested: function(field, value, secret) { page.textEntryRequested(field, value, secret) }
                }
            }
            Column {
                width: parent.width; spacing: 12; visible: page.section==="appearance"
                Text {
                    width: parent.width; text: "Tema de la interfaz"
                    color: page.theme.colors.on_surface; font.pixelSize: 20; font.weight: Font.DemiBold
                }
                AsterSegmentedControl {
                    theme: page.theme
                    options: [{id:"amoled",label:"AMOLED"},{id:"dark",label:"Oscuro"},{id:"light",label:"Claro"}]
                    value: page.theme.appearance
                    onSelected: function(value) { page.commandRequested("mode",value) }
                }
                Text {
                    width: parent.width; text: "Color de acento"
                    color: page.theme.colors.on_surface; font.pixelSize: 20; font.weight: Font.DemiBold
                }
                Text {
                    width: parent.width; text: "Elige una paleta para los controles y las superficies."
                    color: page.theme.colors.on_surface_variant; font.pixelSize: 15; wrapMode: Text.WordWrap
                }
                Flow {
                    width: parent.width; spacing: 6
                    Repeater {
                        model: page.theme.presets
                        delegate: AsterColorSwatch {
                            required property var modelData
                            theme: page.theme; label: modelData.label; sample: modelData.seed
                            checked: page.preferences.themeSeed===modelData.seed && !page.preferences.useWallpaperColors
                            onTriggered: page.commandRequested("theme",modelData.seed)
                        }
                    }
                }
                Rectangle { width: parent.width; height: 1; color: page.theme.colors.outline_variant }
                Text {
                    width: parent.width; text: "Fondo"
                    color: page.theme.colors.on_surface; font.pixelSize: 20; font.weight: Font.DemiBold
                }
                AsterHeroPreview {
                    width: parent.width; theme: page.theme
                    visible: !!page.preferences.backgroundUrl
                    imageUrl: page.preferences.backgroundUrl || ""
                    title: "Fondo actual"
                }
                SettingAction {
                    theme: page.theme; label: "Elegir wallpaper"; iconName: "photos"; description: "Imagen de fondo de la shell"
                    onTriggered: page.commandRequested("wallpaper",null)
                }
                SettingToggle {
                    theme: page.theme; label: "Colores del wallpaper"
                    description: "Generar la paleta a partir del fondo elegido"
                    checked: page.preferences.useWallpaperColors
                    enabled: !!page.preferences.backgroundUrl
                    onToggled: function(value) { page.commandRequested("wallpaperColors",value) }
                }
                SettingAction {
                    theme: page.theme; label: "Quitar wallpaper"; enabled: !!page.preferences.backgroundUrl
                    onTriggered: page.commandRequested("clearWallpaper",null)
                }
                SettingToggle {
                    theme: page.theme; label: "Fondo del juego enfocado"
                    description: "Cambia el wallpaper al seleccionar un juego en Inicio"
                    checked: page.preferences.focusWallpaper
                    onToggled: function(value) { page.preferences.focusWallpaper=value }
                }
                Rectangle { width: parent.width; height: 1; color: page.theme.colors.outline_variant }
                SettingAction {
                    theme: page.theme; label: "Superficies y vidrio"; iconName: "palette"
                    description: "Material del frame y de los elementos, con vista previa"
                    onTriggered: page.navigateRequested("appearance:surfaces")
                }
                SettingToggle {
                    theme: page.theme; label: "AquaSimu"
                    description: "Ondas breves al tocar o cambiar de página"
                    checked: page.preferences.aquaEnabled
                    onToggled: function(value) { page.preferences.aquaEnabled=value }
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
                SettingToggle {
                    theme: page.theme; label: "Animaciones reducidas"
                    description: "Reduce el movimiento de las transiciones."
                    checked: page.preferences.reduceMotion
                    onToggled: function(value) { page.preferences.reduceMotion=value }
                }
                SettingAction {
                    theme: page.theme; label: "Frame e isla"; description: "Muescas, vidrio y duración del movimiento"
                    onTriggered: page.navigateRequested("appearance:surfaces")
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
                SettingToggle {
                    theme: page.theme; label: "Depuración del mando"
                    description: "Mostrar botones, movimientos y destino del foco sobre la interfaz."
                    checked: page.preferences.gamepadDebug
                    onToggled: function(value) { page.preferences.gamepadDebug=value }
                }
                SettingAction {
                    theme: page.theme; label: "Vibración"
                    description: "Intensidad y prueba del mando."
                    onTriggered: page.navigateRequested("haptics")
                }
                SettingAction {
                    theme: page.theme; label: "Mandos conectados"
                    onTriggered: page.navigateRequested("devices")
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
                    theme: page.theme; label: "Seguridad y cuenta"
                    description: "Bloqueo de sesión y protección al suspender"
                    onTriggered: page.navigateRequested("security")
                }
                SettingAction {
                    theme: page.theme; label: "Mando en Dconsole"; description: "Sensibilidad, vibración y suspensión"
                    onTriggered: page.navigateRequested("dc:gamepad")
                }
            }
            Column {
                width: parent.width; spacing: 10; visible: page.section==="security"
                SecurityPage {
                    width: parent.width
                    theme: page.theme
                    preferences: page.preferences
                    sleepLock: page.sleepLock
                    onCommandRequested: function(command,value) { page.commandRequested(command,value) }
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
