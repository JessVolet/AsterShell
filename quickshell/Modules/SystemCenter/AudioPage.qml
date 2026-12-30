pragma ComponentBehavior: Bound
import QtQuick
import Quickshell.Services.Pipewire
import "../../Widgets" as Controls

Item {
    id: page
    required property var theme
    required property var systemData
    required property var preferences
    property bool showBack: true
    signal backRequested()
    readonly property bool simulated: !!systemData.simulated
    readonly property var output: simulated ? null : Pipewire.defaultAudioSink
    readonly property var input: simulated ? null : Pipewire.defaultAudioSource
    readonly property var outputs: simulated ? [] : Pipewire.nodes.values.filter(n => !n.isStream && n.isSink && (n.type & PwNodeType.Audio)!==0)
    readonly property var inputs: simulated ? [] : Pipewire.nodes.values.filter(n => !n.isStream && !n.isSink &&
        (n.type & PwNodeType.Audio)!==0 && (n.type & PwNodeType.Source)!==0)
    PwObjectTracker { objects: page.input ? [page.input] : [] }
    function toggleOutput() {
        if (simulated) { systemData.setMuted(!systemData.muted); return }
        if (output && output.audio) output.audio.muted=!output.audio.muted
    }
    function toggleInput() {
        if (input && input.audio) input.audio.muted=!input.audio.muted
    }
    Controls.ActionChip {
        id: back
        visible: page.showBack
        x: 24; y: 20; theme: page.theme; label: "Volver"
        onTriggered: page.backRequested()
    }
    Text {
        x: page.showBack ? back.x+back.width+16 : 24; y: 26
        text: "Audio"; font.pixelSize: 28; font.weight: Font.DemiBold; color: page.theme.colors.on_surface
    }
    SettingsFlickable {
        id: scroll
        reduceMotion: page.theme.reduceMotion
        x: 24; y: 88; width: parent.width-48; height: Math.max(0,parent.height-104)
        contentWidth: width; contentHeight: body.implicitHeight+16
        clip: true; boundsBehavior: Flickable.StopAtBounds
        Column {
            id: body
            width: scroll.width; spacing: 12
            Text {
                text: "Salida"; color: page.theme.colors.on_surface
                font.pixelSize: 22; font.weight: Font.DemiBold
            }
            Text {
                text: !page.systemData.audioAvailable ? "Sin salida disponible" : (page.systemData.muted ? "Silenciado" :
                    Math.round(page.systemData.volume*100)+"%")
                color: page.theme.colors.on_surface_variant; font.pixelSize: 16
            }
            Controls.AsterSlider {
                width: parent.width; theme: page.theme
                label: "Volumen de salida"
                available: page.systemData.audioAvailable
                value: page.systemData.muted ? 0 : page.systemData.volume
                onChanged: function(value) { page.systemData.setVolume(value) }
            }
            Controls.ActionChip {
                theme: page.theme; enabled: page.systemData.audioAvailable
                label: page.systemData.muted ? "Activar sonido" : "Silenciar salida"
                onTriggered: page.toggleOutput()
            }
            SettingToggle {
                theme: page.theme
                label: "Borde reactivo al audio"
                description: "Analiza temporalmente la salida de PipeWire cuando el reproductor está visible."
                checked: page.preferences.audioReactive
                onToggled: function(value) { page.preferences.audioReactive=value }
            }
            Text {
                visible: page.preferences.audioReactive
                width: parent.width
                text: page.preferences.reduceMotion ? "Suspendido por movimiento reducido." :
                    page.systemData.audioPulse && page.systemData.audioPulse.state === "unavailable"
                        ? "Captura no disponible. Comprueba PipeWire, wpctl y pw-record." :
                    page.systemData.audioPulse && page.systemData.audioPulse.state === "active"
                        ? "Analizando la salida de audio." : "En espera de un reproductor visible."
                wrapMode: Text.WordWrap
                color: page.theme.colors.on_surface_variant
                font.pixelSize: 14
            }
            Repeater {
                model: page.outputs
                delegate: SettingAction {
                    required property var modelData
                    theme: page.theme
                    label: modelData.description || modelData.name
                    description: page.output === modelData ? "Salida actual" : "Dispositivo de salida"
                    checked: page.output === modelData
                    trailing: checked ? "✓" : "›"
                    onTriggered: Pipewire.preferredDefaultAudioSink=modelData
                }
            }
            Text {
                text: "Entrada"; color: page.theme.colors.on_surface
                font.pixelSize: 22; font.weight: Font.DemiBold
            }
            Text {
                text: !page.input || !page.input.audio ? "Sin entrada disponible" :
                    page.input.audio.muted ? "Micrófono silenciado" : Math.round(page.input.audio.volume*100)+"%"
                color: page.theme.colors.on_surface_variant; font.pixelSize: 16
            }
            Controls.TouchSlider {
                width: parent.width; theme: page.theme
                available: !!page.input && !!page.input.audio
                value: available ? page.input.audio.volume : 0
                onChanged: function(value) {
                    if (page.input && page.input.audio) page.input.audio.volume=value
                }
            }
            Controls.ActionChip {
                theme: page.theme; enabled: !!page.input && !!page.input.audio
                label: page.input && page.input.audio && page.input.audio.muted ? "Activar micrófono" : "Silenciar micrófono"
                onTriggered: page.toggleInput()
            }
            Repeater {
                model: page.inputs
                delegate: SettingAction {
                    required property var modelData
                    theme: page.theme
                    label: modelData.description || modelData.name
                    description: page.input === modelData ? "Entrada actual" : "Dispositivo de entrada"
                    checked: page.input === modelData
                    trailing: checked ? "✓" : "›"
                    onTriggered: Pipewire.preferredDefaultAudioSource=modelData
                }
            }
        }
    }
}
