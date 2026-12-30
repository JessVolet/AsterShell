pragma ComponentBehavior: Bound
import QtQuick
import QtCore
import Quickshell
import Quickshell.Io
import "../../Widgets"

// Dedicated settings page for configuring 3-finger and 4-finger global touch gestures.
// Saves directly to ~/.config/aster-shell/touch-gestures.json which touch_gestures.sh
// hot-reloads on mtime change (no daemon restart required).
Item {
    id: page
    required property var theme
    property var preferences: null
    property bool showBack: true
    signal backRequested()

    readonly property bool motionReduced: !!(page.preferences && page.preferences.reduceMotion)
    readonly property string configPath: StandardPaths.writableLocation(StandardPaths.GenericConfigLocation) + "/aster-shell/touch-gestures.json"

    readonly property var defaults: ({
        swipe3_up: "overview",
        swipe3_down: "launcher",
        swipe3_left: "column-right",
        swipe3_right: "column-left",
        tap3: "keyboard",
        swipe4_up: "workspace-down",
        swipe4_down: "workspace-up",
        swipe4_left: "none",
        swipe4_right: "none",
        tap4: "overview"
    })

    readonly property var actionOptions: [
        {id: "none", label: "Desactivado"},
        {id: "overview", label: "Overview de Niri"},
        {id: "keyboard", label: "Teclado virtual"},
        {id: "launcher", label: "Inicio / Launcher"},
        {id: "island", label: "Isla dinámica"},
        {id: "control", label: "Centro de control"},
        {id: "actions", label: "Acciones de ventana"},
        {id: "column-left", label: "Ventana izquierda"},
        {id: "column-right", label: "Ventana derecha"},
        {id: "workspace-up", label: "Workspace arriba"},
        {id: "workspace-down", label: "Workspace abajo"},
        {id: "fullscreen", label: "Pantalla completa"},
        {id: "close", label: "Cerrar ventana"}
    ]

    property var mapping: Object.assign({}, defaults)
    property string statusNote: ""

    function actionLabel(id) {
        const match = actionOptions.find(function(o) { return o.id === id })
        return match ? match.label : id
    }

    function cycleAction(gestureKey, delta) {
        const cur = mapping[gestureKey] || "none"
        let idx = actionOptions.findIndex(function(o) { return o.id === cur })
        if (idx < 0) idx = 0
        const nextIdx = (idx + delta + actionOptions.length) % actionOptions.length
        const nextMap = Object.assign({}, mapping)
        nextMap[gestureKey] = actionOptions[nextIdx].id
        mapping = nextMap
        saveConfig()
    }

    function saveConfig() {
        const json = JSON.stringify(mapping, null, 2) + "\n"
        saveProc.command = ["sh", "-c", 'mkdir -p "$(dirname "$1")" && printf "%s" "$2" > "$1"', "save", configPath, json]
        saveProc.running = true
    }

    function restoreDefaults() {
        mapping = Object.assign({}, defaults)
        saveConfig()
    }

    function loadConfig() {
        readProc.running = true
    }

    Component.onCompleted: loadConfig()

    Process {
        id: readProc
        command: ["sh", "-c", 'cat "$1" 2>/dev/null || true', "read", page.configPath]
        stdout: StdioCollector {
            onStreamFinished: {
                const raw = (text || "").trim()
                if (!raw) return
                try {
                    const parsed = JSON.parse(raw)
                    if (parsed && typeof parsed === "object") {
                        page.mapping = Object.assign({}, page.defaults, parsed)
                    }
                } catch (e) {
                    page.statusNote = "Archivo de gestos inválido; usando valores por defecto."
                }
            }
        }
    }

    Process {
        id: saveProc
        onExited: function(code) {
            page.statusNote = code === 0
                ? "Guardado en " + page.configPath + " (recarga automática)"
                : "No se pudo guardar la configuración (" + code + ")."
        }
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
            spacing: 12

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
                    Text { anchors.centerIn: parent; text: "‹"; color: page.theme.colors.on_surface; font.pixelSize: 32 }
                    MouseArea { anchors.fill: parent; enabled: page.showBack; onClicked: page.backRequested() }
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Gestos táctiles"
                    color: page.theme.colors.on_surface
                    font.pixelSize: 30
                    font.weight: Font.Bold
                }
            }

            Text {
                width: parent.width
                text: "Asigna qué hace cada gesto de 3 y 4 dedos. Los gestos de 2 dedos quedan libres para scroll y zoom en las apps. Al tocar una fila cambias su acción y se guarda al instante."
                color: page.theme.colors.on_surface_variant
                font.pixelSize: 15
                wrapMode: Text.WordWrap
            }

            Text {
                text: "3 dedos"
                color: page.theme.colors.on_surface
                font.pixelSize: 20
                font.weight: Font.DemiBold
            }

            Repeater {
                model: [
                    {key: "swipe3_up", label: "Deslizar arriba"},
                    {key: "swipe3_down", label: "Deslizar abajo"},
                    {key: "swipe3_left", label: "Deslizar izquierda"},
                    {key: "swipe3_right", label: "Deslizar derecha"},
                    {key: "tap3", label: "Tap rápido"}
                ]
                delegate: SettingAction {
                    required property var modelData
                    width: body.width
                    theme: page.theme
                    label: modelData.label
                    description: page.actionLabel(page.mapping[modelData.key])
                    onTriggered: page.cycleAction(modelData.key, 1)
                }
            }

            Text {
                text: "4 dedos"
                color: page.theme.colors.on_surface
                font.pixelSize: 20
                font.weight: Font.DemiBold
            }

            Repeater {
                model: [
                    {key: "swipe4_up", label: "Deslizar arriba"},
                    {key: "swipe4_down", label: "Deslizar abajo"},
                    {key: "swipe4_left", label: "Deslizar izquierda"},
                    {key: "swipe4_right", label: "Deslizar derecha"},
                    {key: "tap4", label: "Tap rápido"}
                ]
                delegate: SettingAction {
                    required property var modelData
                    width: body.width
                    theme: page.theme
                    label: modelData.label
                    description: page.actionLabel(page.mapping[modelData.key])
                    onTriggered: page.cycleAction(modelData.key, 1)
                }
            }

            ActionChip {
                theme: page.theme
                label: "Restaurar gestos por defecto"
                onTriggered: page.restoreDefaults()
            }

            Text {
                width: parent.width
                visible: page.statusNote.length > 0
                text: page.statusNote
                color: page.theme.colors.primary
                font.pixelSize: 13
                wrapMode: Text.WordWrap
            }
        }
    }
}
