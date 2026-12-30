pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import "../../Widgets"
import "../../Services/FrameSettings.js" as Settings
import "../../Services/System/IslandActivities.js" as Activities

// Opciones reales de la isla de estado. Reutiliza FramePreferences (islandWidget,
// tabWidth, panelWidth, notchRadius y motionMs) mediante su contrato normalizado.
// El movimiento reducido y el guardado de frameJson pertenecen a StateStore y se
// consultan aquí sin duplicar sus controles.
Item {
    id: page
    required property var theme
    // StateStore es opcional: solo se usa para el movimiento reducido y el
    // guardado global. FramePreferences es el proveedor de estas opciones.
    property var preferences: null
    property var framePreferences: null
    property bool showBack: true
    property string niriStatus: ""
    signal backRequested()

    readonly property string niriHelperPath: Quickshell.shellPath("Services/System/apply_niri_layout.sh")

    Process {
        id: niriProc
        stdout: StdioCollector {
            onStreamFinished: {
                const msg = (text || "").trim()
                if (msg) page.niriStatus = msg
            }
        }
        stderr: StdioCollector {
            onStreamFinished: {
                const msg = (text || "").trim()
                if (msg) page.niriStatus = msg
            }
        }
    }

    function runNiriLayout(mode) {
        if (!page.preferences) return
        const g = String(page.preferences.niriGaps)
        const b = String(page.preferences.niriBorderWidth)
        const r = String(page.preferences.niriCornerRadius)
        niriProc.command = ["bash", page.niriHelperPath, mode, g, b, r]
        niriProc.running = true
    }

    readonly property var frameStore: page.framePreferences && page.framePreferences.values
        ? page.framePreferences
        : (page.preferences && page.preferences.values ? page.preferences : null)
    readonly property bool available: !!page.frameStore && typeof page.frameStore.setValue === "function"
    readonly property var values: page.frameStore && page.frameStore.values
        ? page.frameStore.values
        : Settings.normalize(null)
    readonly property bool motionReduced: (page.preferences && page.preferences.reduceMotion === true)
        || !!(page.theme && page.theme.reduceMotion === true)
    readonly property bool changed: page.values.islandWidget !== Settings.defaults.islandWidget
        || page.values.tabWidth !== Settings.defaults.tabWidth
        || page.values.panelWidth !== Settings.defaults.panelWidth
        || page.values.notchRadius !== Settings.defaults.notchRadius
        || page.values.motionMs !== Settings.defaults.motionMs

    function setValue(key, value) {
        if (page.available) page.frameStore.setValue(key, value)
    }

    function restoreDefaults() {
        if (!page.available) return
        for (const key of ["islandWidget", "tabWidth", "panelWidth", "notchRadius", "motionMs"])
            page.frameStore.setValue(key, Settings.defaults[key])
    }

    SettingsFlickable {
        id: scroll
        anchors.fill: parent
        anchors.margins: 24
        reduceMotion: page.motionReduced
        contentWidth: width
        contentHeight: body.implicitHeight + 24
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        Column {
            id: body
            width: scroll.width
            spacing: 14

            Row {
                width: parent.width
                spacing: 12

                Rectangle {
                    visible: page.showBack
                    width: visible ? 44 : 0
                    height: 44
                    radius: 22
                    color: page.theme.colors.surface_container_high
                    border.width: activeFocus ? 2 : 0
                    border.color: page.theme.colors.primary
                    readonly property bool gamepadFocusable: visible
                    function gamepadActivate() { page.backRequested() }
                    activeFocusOnTab: visible
                    Accessible.role: Accessible.Button
                    Accessible.name: "Volver"
                    Accessible.onPressAction: gamepadActivate()

                    Text {
                        anchors.centerIn: parent
                        text: "‹"
                        color: page.theme.colors.on_surface
                        font.pixelSize: 32
                    }
                    MouseArea {
                        anchors.fill: parent
                        enabled: page.showBack
                        onClicked: page.backRequested()
                    }
                    Keys.onPressed: function(event) {
                        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
                            page.backRequested()
                            event.accepted = true
                        }
                    }
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.max(1, parent.width - (page.showBack ? 44 + parent.spacing : 0))
                    text: "Isla dinámica"
                    color: page.theme.colors.on_surface
                    font.pixelSize: 30
                    font.weight: Font.Bold
                    elide: Text.ElideRight
                }
            }

            Text {
                width: parent.width
                text: "Configura la isla de estado superior y el panel que se despliega desde ella. Los cambios se aplican en vivo y se guardan en las preferencias de superficie."
                color: page.theme.colors.on_surface_variant
                font.pixelSize: 16
                wrapMode: Text.WordWrap
            }

            Rectangle {
                visible: !page.available
                width: parent.width
                height: unavailableText.implicitHeight + 28
                radius: 16
                color: page.theme.colors.surface_container

                Text {
                    id: unavailableText
                    x: 14
                    y: 14
                    width: parent.width - 28
                    text: "Las preferencias de la isla no están enlazadas en esta vista. Conecta FramePreferences para editar estos valores."
                    color: page.theme.colors.on_surface_variant
                    font.pixelSize: 14
                    wrapMode: Text.WordWrap
                }
            }

            Text {
                width: parent.width
                text: "Widget de la isla"
                color: page.theme.colors.on_surface
                font.pixelSize: 20
                font.weight: Font.DemiBold
            }
            Text {
                width: parent.width
                text: "Contenido adicional bajo la isla de estado. «Música» muestra el reproductor compacto o un acceso al panel de reproducción."
                color: page.theme.colors.on_surface_variant
                font.pixelSize: 15
                wrapMode: Text.WordWrap
            }
            AsterSegmentedControl {
                theme: page.theme
                enabled: page.available
                opacity: enabled ? 1 : 0.55
                options: [
                    {id: "none", label: "Sin widget"},
                    {id: "media", label: "Música"}
                ]
                value: page.values.islandWidget === "media" ? "media" : "none"
                onSelected: function(value) { page.setValue("islandWidget", value) }
            }
            Text {
                width: parent.width
                visible: page.values.islandWidget !== "media"
                text: "La isla conserva su encabezado de estado y el acceso al centro de control."
                color: page.theme.colors.on_surface_variant
                font.pixelSize: 14
                wrapMode: Text.WordWrap
            }

            Text {
                width: parent.width
                text: "Actividades de la isla"
                color: page.theme.colors.on_surface
                font.pixelSize: 20
                font.weight: Font.DemiBold
            }
            Text {
                width: parent.width
                text: "Elige qué estados aparecen en el encabezado y su orden. El acceso al centro de control permanece disponible."
                color: page.theme.colors.on_surface_variant
                wrapMode: Text.WordWrap
            }
            Repeater {
                model: page.preferences ? Activities.normalize(page.preferences.islandActivitiesJson) : []
                delegate: Row {
                    required property var modelData
                    required property int index
                    id: activityRow
                    width: body.width
                    spacing: 8
                    SettingToggle {
                        width: Math.max(100, parent.width - 112)
                        theme: page.theme
                        label: activityRow.modelData.label
                        checked: activityRow.modelData.visible
                        onToggled: function(value) {
                            const items = Activities.normalize(page.preferences.islandActivitiesJson)
                            items[activityRow.index].visible = value
                            page.preferences.islandActivitiesJson = JSON.stringify(items)
                        }
                    }
                    Repeater {
                        model: [-1, 1]
                        delegate: Rectangle {
                            required property int modelData
                            width: 44; height: 44; radius: 22
                            color: page.theme.colors.surface_container_high
                            border.width: activeFocus ? 2 : 0
                            border.color: page.theme.colors.primary
                            readonly property bool gamepadFocusable: enabled
                            enabled: modelData < 0 ? activityRow.index > 0 : activityRow.index < 2
                            function gamepadActivate() {
                                const items = Activities.move(Activities.normalize(page.preferences.islandActivitiesJson), activityRow.index, modelData)
                                page.preferences.islandActivitiesJson = JSON.stringify(items)
                            }
                            Text { anchors.centerIn: parent; text: parent.modelData < 0 ? "↑" : "↓"; color: page.theme.colors.on_surface }
                            MouseArea { anchors.fill: parent; onClicked: parent.gamepadActivate() }
                            Keys.onPressed: function(event) {
                                if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
                                    gamepadActivate(); event.accepted = true
                                }
                            }
                        }
                    }
                }
            }

            Rectangle {
                width: parent.width
                height: 1
                color: page.theme.colors.outline_variant
            }

            Text {
                width: parent.width
                text: "Geometría y movimiento"
                color: page.theme.colors.on_surface
                font.pixelSize: 20
                font.weight: Font.DemiBold
            }
            Text {
                width: parent.width
                text: "Valores en píxeles lógicos y milisegundos. Los límites son los mismos que valida FrameSettings."
                color: page.theme.colors.on_surface_variant
                font.pixelSize: 15
                wrapMode: Text.WordWrap
            }

            Repeater {
                model: [
                    {key: "tabWidth", label: "Ancho de isla", unit: "px",
                        description: "Ancho de la isla compacta y del encabezado de estado."},
                    {key: "panelWidth", label: "Ancho del panel", unit: "px",
                        description: "Ancho de la isla expandida y de las vistas de estado."},
                    {key: "notchRadius", label: "Radio de muesca", unit: "px",
                        description: "Curvatura de los hombros y de la muesca superior."},
                    {key: "motionMs", label: "Duración del movimiento", unit: "ms",
                        description: "Duración base de las transiciones de paneles y contenido."}
                ]
                delegate: Column {
                    id: setting
                    required property var modelData
                    width: body.width
                    spacing: 2
                    readonly property real low: Settings.limits[modelData.key][0]
                    readonly property real high: Settings.limits[modelData.key][1]
                    readonly property real current: page.values[modelData.key]
                    Text {
                        width: parent.width
                        text: setting.modelData.label + "  ·  " + setting.current + " " + setting.modelData.unit
                        color: page.theme.colors.on_surface
                        font.pixelSize: 16
                        elide: Text.ElideRight
                    }
                    TouchSlider {
                        width: parent.width
                        theme: page.theme
                        available: page.available
                        opacity: available ? 1 : 0.55
                        value: (setting.current - setting.low) / (setting.high - setting.low)
                        Accessible.name: setting.modelData.label
                        Accessible.description: setting.modelData.description
                        onChanged: function(value) {
                            page.setValue(setting.modelData.key,
                                Math.round(setting.low + value * (setting.high - setting.low)))
                        }
                    }
                    Text {
                        width: parent.width
                        text: setting.modelData.description + " Rango: "
                            + setting.low + "–" + setting.high + " " + setting.modelData.unit + "."
                        color: page.theme.colors.on_surface_variant
                        font.pixelSize: 13
                        wrapMode: Text.WordWrap
                    }
                }
            }

            Text {
                width: parent.width
                visible: page.motionReduced
                text: "Movimiento reducido está activo: las transiciones de la isla se muestran sin animación. El ajuste global se cambia en Accesibilidad y este valor se conserva para cuando vuelvas a activar el movimiento."
                color: page.theme.colors.on_surface_variant
                font.pixelSize: 14
                wrapMode: Text.WordWrap
            }

            Rectangle {
                width: parent.width
                height: 1
                color: page.theme.colors.outline_variant
            }

            Text {
                width: parent.width
                text: "Resumen actual"
                color: page.theme.colors.on_surface
                font.pixelSize: 20
                font.weight: Font.DemiBold
            }

            Rectangle {
                width: parent.width
                height: summary.implicitHeight + 28
                radius: 16
                color: page.theme.colors.surface_container

                Column {
                    id: summary
                    anchors.fill: parent
                    anchors.margins: 14
                    spacing: 4

                    Text {
                        width: parent.width
                        text: "Widget: " + (page.values.islandWidget === "media" ? "Música" : "Sin widget")
                        color: page.theme.colors.on_surface
                        font.pixelSize: 15
                        elide: Text.ElideRight
                    }
                    Text {
                        width: parent.width
                        text: "Isla compacta: " + page.values.tabWidth + " px · Muesca: "
                            + page.values.notchRadius + " px"
                        color: page.theme.colors.on_surface_variant
                        font.pixelSize: 14
                        wrapMode: Text.WordWrap
                    }
                    Text {
                        width: parent.width
                        text: "Panel expandido: " + page.values.panelWidth + " px"
                        color: page.theme.colors.on_surface_variant
                        font.pixelSize: 14
                        wrapMode: Text.WordWrap
                    }
                    Text {
                        width: parent.width
                        text: "Movimiento: " + page.values.motionMs + " ms"
                            + (page.motionReduced ? " · reducido activo" : "")
                        color: page.theme.colors.on_surface_variant
                        font.pixelSize: 14
                        wrapMode: Text.WordWrap
                    }
                }
            }

            ActionChip {
                theme: page.theme
                label: "Restaurar isla y movimiento"
                enabled: page.available && page.changed
                opacity: enabled ? 1 : 0.55
                onTriggered: page.restoreDefaults()
            }

            Text {
                width: parent.width
                text: "Frame, CardInicio y Elementos se ajustan por separado en Apariencia → Superficies y vidrio. El orden de las tarjetas del centro de control se edita desde el propio centro."
                color: page.theme.colors.on_surface_variant
                font.pixelSize: 13
                wrapMode: Text.WordWrap
            }

            Rectangle {
                width: parent.width
                height: 1
                color: page.theme.colors.outline_variant
            }

            Text {
                width: parent.width
                text: "Mini-Frame del SO y Niri"
                color: page.theme.colors.on_surface
                font.pixelSize: 20
                font.weight: Font.DemiBold
            }
            Text {
                width: parent.width
                text: "El mini-frame perimetral es 100% click-through fuera del launcher. La gestión de gaps, bordes y esquinas de Niri viene desactivada por defecto para no modificar tu config.kdl; al activarla se crea un respaldo automático en ~/.config/niri/config.kdl.aster-original."
                color: page.theme.colors.on_surface_variant
                font.pixelSize: 14
                wrapMode: Text.WordWrap
            }

            SettingToggle {
                width: parent.width
                theme: page.theme
                label: "Mini-Frame perimetral fuera del launcher"
                checked: !!page.preferences && page.preferences.miniFrameEnabled
                onToggled: function(value) {
                    if (page.preferences) page.preferences.miniFrameEnabled = value
                }
            }

            Column {
                width: parent.width
                spacing: 8
                visible: !!page.preferences && page.preferences.miniFrameEnabled
                Repeater {
                    model: [
                        {key: "miniFrameThickness", label: "Grosor del Mini-Frame", unit: "px", low: 0, high: 28},
                        {key: "miniFrameRadius", label: "Radio de esquinas del Mini-Frame", unit: "px", low: 0, high: 48},
                        {key: "miniFrameOpacity", label: "Opacidad del Mini-Frame", unit: "%", low: 20, high: 100}
                    ]
                    delegate: Column {
                        id: mfItem
                        required property var modelData
                        width: parent.width
                        spacing: 2
                        readonly property int curVal: page.preferences ? page.preferences[modelData.key] : 0
                        Text {
                            width: parent.width
                            text: mfItem.modelData.label + "  ·  " + mfItem.curVal + " " + mfItem.modelData.unit
                            color: page.theme.colors.on_surface
                            font.pixelSize: 15
                        }
                        TouchSlider {
                            width: parent.width
                            theme: page.theme
                            available: !!page.preferences
                            value: (mfItem.curVal - mfItem.modelData.low) / (mfItem.modelData.high - mfItem.modelData.low)
                            onChanged: function(val) {
                                if (!page.preferences) return
                                page.preferences[mfItem.modelData.key] = Math.round(mfItem.modelData.low + val * (mfItem.modelData.high - mfItem.modelData.low))
                            }
                        }
                    }
                }
            }

            SettingToggle {
                width: parent.width
                theme: page.theme
                label: "Gestionar layout de Niri (gaps y bordes)"
                checked: !!page.preferences && page.preferences.niriLayoutManaged
                onToggled: function(value) {
                    if (!page.preferences) return
                    page.preferences.niriLayoutManaged = value
                    page.runNiriLayout(value ? "enable" : "disable")
                }
            }

            Column {
                width: parent.width
                spacing: 8
                visible: !!page.preferences && page.preferences.niriLayoutManaged
                Repeater {
                    model: [
                        {key: "niriGaps", label: "Gaps entre apps", unit: "px", low: 0, high: 32},
                        {key: "niriBorderWidth", label: "Borde de apps", unit: "px", low: 0, high: 8},
                        {key: "niriCornerRadius", label: "Radio de esquinas", unit: "px", low: 0, high: 32}
                    ]
                    delegate: Column {
                        id: niriItem
                        required property var modelData
                        width: parent.width
                        spacing: 2
                        readonly property int curVal: page.preferences ? page.preferences[modelData.key] : 0
                        Text {
                            width: parent.width
                            text: niriItem.modelData.label + "  ·  " + niriItem.curVal + " " + niriItem.modelData.unit
                            color: page.theme.colors.on_surface
                            font.pixelSize: 15
                        }
                        TouchSlider {
                            width: parent.width
                            theme: page.theme
                            available: !!page.preferences
                            value: (niriItem.curVal - niriItem.modelData.low) / (niriItem.modelData.high - niriItem.modelData.low)
                            onChanged: function(val) {
                                if (!page.preferences) return
                                page.preferences[niriItem.modelData.key] = Math.round(niriItem.modelData.low + val * (niriItem.modelData.high - niriItem.modelData.low))
                                page.runNiriLayout("update")
                            }
                        }
                    }
                }
            }

            Row {
                spacing: 10
                ActionChip {
                    theme: page.theme
                    label: "Restaurar backup de Niri"
                    enabled: !!page.preferences
                    onTriggered: {
                        if (page.preferences) page.preferences.niriLayoutManaged = false
                        page.runNiriLayout("restore")
                    }
                }
            }

            Text {
                width: parent.width
                visible: page.niriStatus.length > 0
                text: page.niriStatus
                color: page.theme.colors.primary
                font.pixelSize: 13
                wrapMode: Text.WordWrap
            }
        }
    }
}
