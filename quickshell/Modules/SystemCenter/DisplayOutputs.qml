pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import "../../Widgets"

Column {
    id: page
    required property var theme
    spacing: 10
    readonly property string executable: Quickshell.env("VSHELL_EXECUTABLE") || ""
    property var outputs: ({})
    property string selected: ""
    property string targetMode: ""
    property string message: ""
    property string trialState: ""
    property int seconds: 0
    property bool querying: false
    property string scaleNote: ""
    property real targetScale: 1
    signal trialStarted()
    readonly property var output: outputs[selected] || null
    readonly property real currentScale: output && output.logical && typeof output.logical.scale === "number"
        ? output.logical.scale : 1.0
    function setScale(val) {
        if (!selected || scaleProc.running || trial.running) return
        targetScale = val
        scaleProc.command = ["niri", "msg", "output", selected, "scale", String(val)]
        scaleProc.running = true
    }
    readonly property var modes: output && Array.isArray(output.modes) ? output.modes : []
    function modeId(mode) {
        if (!mode) return ""
        const mhz = Number(mode.refresh_rate)
        return mode.width + "x" + mode.height + "@" + Math.floor(mhz / 1000) + "." + String(mhz % 1000).padStart(3,"0")
    }
    function modeLabel(mode) {
        return mode.width + " × " + mode.height + " · " + (mode.refresh_rate / 1000).toFixed(2) + " Hz"
    }
    function refresh() {
        if (!executable || query.running || trial.running) return
        querying = true
        query.running = true
    }
    function begin(mode) {
        if (!executable || trial.running || !output || output.is_custom_mode) return
        targetMode = modeId(mode)
        trialState = "starting"
        message = "Preparando la prueba de pantalla…"
        trial.running = true
    }
    function confirm() {
        if (trial.running && trialState === "trial") trial.write("confirm\n")
    }
    function cancel() {
        if (trial.running) trial.write("cancel\n")
    }
    Component.onCompleted: refresh()
    Process {
        id: query
        command: [page.executable, "helper", "display-info"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const data = JSON.parse(text)
                    page.outputs = data || ({})
                    const names = Object.keys(page.outputs).sort()
                    if (!page.outputs[page.selected]) page.selected = names.length ? names[0] : ""
                    page.message = names.length ? "" : "Niri no reportó pantallas."
                } catch (_) { page.message = "No se pudieron consultar las pantallas de Niri." }
                page.querying = false
            }
        }
        onExited: function(code) {
            page.querying = false
            if (code !== 0) page.message = "Niri no está disponible para esta sesión."
        }
    }
    Process {
        id: trial
        command: [page.executable, "helper", "display-trial", page.selected, page.targetMode]
        stdinEnabled: true
        stdout: SplitParser {
            onRead: function(line) {
                let event
                try { event = JSON.parse(line) } catch (_) { return }
                page.trialState = event.state || ""
                if (event.state === "trial") {
                    page.seconds = event.seconds || 15
                    page.message = "Confirma la imagen antes de que termine la cuenta atrás."
                    countdown.restart()
                    page.trialStarted()
                } else {
                    countdown.stop()
                    page.message = event.state === "confirmed" ? "Modo confirmado para esta sesión de Niri."
                        : event.state === "reverted" ? "Se restauró el modo anterior."
                        : "No se pudo restaurar el modo. Revisa la salida de Niri."
                }
            }
        }
        onExited: function(code) {
            countdown.stop()
            if (code !== 0) page.message = "No se pudo aplicar el modo. Comprueba la salida de Niri."
            page.trialState = ""
            Qt.callLater(page.refresh)
        }
    }
    Timer {
        id: countdown
        interval: 1000
        repeat: true
        onTriggered: page.seconds = Math.max(0, page.seconds - 1)
    }
    Process {
        id: scaleProc
        onExited: function(code) {
            if (code === 0) {
                page.scaleNote = "Escala aplicada: " + Math.round(page.targetScale * 100) + "% en " + page.selected
                Qt.callLater(page.refresh)
            } else {
                page.scaleNote = "No se pudo cambiar la escala en Niri (" + code + ")."
            }
        }
    }
    Component.onDestruction: if (trial.running) trial.write("cancel\n")
    Text {
        text: "Pantallas de Niri"
        color: page.theme.colors.on_surface
        font.pixelSize: 21
        font.weight: Font.DemiBold
    }
    Text {
        width: parent.width
        text: page.message || (!page.executable ? "El ejecutable de V-Shell no está disponible." :
            "Los cambios de modo son temporales para Niri. Confirma en 15 segundos para conservarlos durante la sesión.")
        color: page.theme.colors.on_surface_variant
        wrapMode: Text.WordWrap
    }
    SettingAction {
        theme: page.theme
        label: "Actualizar pantallas"
        enabled: !!page.executable && !trial.running && !page.querying
        onTriggered: page.refresh()
    }
    SettingAction {
        theme: page.theme
        visible: page.trialState === "trial"
        label: "Conservar modo · " + page.seconds + " s"
        onTriggered: page.confirm()
    }
    SettingAction {
        theme: page.theme
        visible: page.trialState === "trial"
        label: "Restaurar modo anterior"
        onTriggered: page.cancel()
    }
    Repeater {
        model: Object.keys(page.outputs).sort()
        delegate: SettingAction {
            required property string modelData
            theme: page.theme
            label: modelData
            description: [page.outputs[modelData].make, page.outputs[modelData].model].filter(Boolean).join(" · ")
            checked: page.selected === modelData
            enabled: !trial.running
            onTriggered: page.selected = modelData
        }
    }
    Text {
        visible: !!page.output
        text: "Escala de apps y sistema (" + page.selected + ")"
        color: page.theme.colors.on_surface
        font.pixelSize: 18
        font.weight: Font.DemiBold
    }
    Text {
        visible: !!page.output
        width: parent.width
        text: "Ajusta el tamaño de Firefox, Spotify y todas las apps externas en esta salida de Niri. Actual: " + Math.round(page.currentScale * 100) + "%."
        color: page.theme.colors.on_surface_variant
        font.pixelSize: 14
        wrapMode: Text.WordWrap
    }
    AsterSegmentedControl {
        visible: !!page.output
        width: parent.width
        theme: page.theme
        enabled: !scaleProc.running && !trial.running
        options: [
            {id: "1", label: "100%"},
            {id: "1.25", label: "125%"},
            {id: "1.5", label: "150%"},
            {id: "1.75", label: "175%"},
            {id: "2", label: "200%"}
        ]
        value: {
            const opts = [1, 1.25, 1.5, 1.75, 2]
            let best = 1
            for (let i = 0; i < opts.length; i++) {
                if (Math.abs(page.currentScale - opts[i]) < Math.abs(page.currentScale - best))
                    best = opts[i]
            }
            return String(best)
        }
        onSelected: function(val) { page.setScale(Number(val)) }
    }
    Text {
        visible: page.scaleNote.length > 0
        width: parent.width
        text: page.scaleNote
        color: page.theme.colors.primary
        font.pixelSize: 13
        wrapMode: Text.WordWrap
    }
    Text {
        visible: !!page.output
        text: "Modos de " + page.selected
        color: page.theme.colors.on_surface
        font.pixelSize: 18
        font.weight: Font.DemiBold
    }
    Repeater {
        model: page.modes
        delegate: SettingAction {
            required property var modelData
            required property int index
            theme: page.theme
            label: page.modeLabel(modelData)
            checked: !!page.output && page.output.current_mode === index
            description: checked ? "Modo actual" : "Probar con reversión automática"
            enabled: !checked && !trial.running && !!page.output && !page.output.is_custom_mode
                && page.output.current_mode !== null && page.output.current_mode !== undefined
            onTriggered: page.begin(modelData)
        }
    }
}
