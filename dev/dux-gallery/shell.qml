import QtQuick
import Quickshell
import Quickshell.Io
import qs.DCommon.Common as DC
import qs.DCommon.Widgets as D
import qs.DCommon.Settings as S
import "./Services/dux" as Bridge
import "./Services/Viewport.js" as Viewport

FloatingWindow {
    id: window
    implicitWidth: 900
    implicitHeight: 650
    title: "Aster · Galería DCommon"
    color: paletteTheme.colors.surface

    QtObject {
        id: prefs
        property bool reduceMotion: false
        property string appearance: "dark"
        property real uiScalePercent: 100
    }
    FileView {
        id: palettes
        path: Qt.resolvedUrl("palettes.json")
        blockLoading: true
    }
    QtObject {
        id: paletteTheme
        readonly property string mode: prefs.appearance === "light" ? "light" : "dark"
        readonly property var colors: {
            let all = JSON.parse(palettes.text() || "{}")
            let base = all[mode] || all.dark
            if (!base) return ({})
            if (prefs.appearance !== "amoled") return base
            return Object.assign({}, base, {surface:"#000000", surface_dim:"#000000",
                surface_container_lowest:"#000000", surface_container_low:"#0c0c12",
                surface_container:"#101016", surface_container_high:"#191921",
                surface_container_highest:"#24242e"})
        }
    }
    Bridge.DuxThemeBridge { id: bridge; theme: paletteTheme; preferences: prefs }
    Binding { target: DC.Style; property: "theme"; value: bridge }
    Binding { target: DC.Style; property: "settings"; value: prefs }

    readonly property var styleRoleBindings: DC.Style.roleBindings
    // Match the shell's logical viewport, including its small-screen limits.
    Item {
        id: viewport
        readonly property real factor: Viewport.scale(window.width, window.height, prefs.uiScalePercent)
        width: window.width / factor
        height: window.height / factor
        transformOrigin: Item.TopLeft
        scale: factor
        Column {
            id: gallery
            anchors.fill: parent
            anchors.margins: 24
            spacing: 14
            Text { text: "Galería DCommon"; color: DC.Style.surfaceText; font.pixelSize: 28 }
            Row {
                spacing: 8
                Repeater {
                    model: ["amoled", "dark", "light"]
                    delegate: D.DButton {
                        required property string modelData
                        text: ({amoled:"AMOLED", dark:"Oscuro", light:"Claro"})[modelData]
                        variant: prefs.appearance === modelData ? "filled" : "tonal"
                        onClicked: prefs.appearance = modelData
                    }
                }
                D.DButton {
                    text: prefs.reduceMotion ? "Movimiento reducido" : "Movimiento normal"
                    variant: "tonal"
                    onClicked: prefs.reduceMotion = !prefs.reduceMotion
                }
            }
            D.DSlider { width: parent.width; value: 50; unit: "%"; showValue: true }
            D.DToggle { text: "Activar opción"; checked: enabledOption.value; onToggled: function(v) { enabledOption.value=v } }
            QtObject { id: enabledOption; property bool value: true }
            S.SettingsRow {
                width: parent.width
                title: "Fila de ajustes"
                subtitle: "Control compartido con V-Shell"
                clickable: true
                showChevron: true
                onClicked: enabledOption.value = !enabledOption.value
            }
            D.DListView {
                width: parent.width
                height: Math.max(50, viewport.height-370)
                clip: true
                model: ["Inicio", "Biblioteca", "Audio", "Red", "Energía", "Controles"]
                delegate: D.DButton {
                    required property string modelData
                    width: ListView.view.width
                    text: modelData
                    variant: "text"
                }
            }
        }
    }
    Timer {
        interval: 150
        running: Quickshell.env("ASTER_DUX_CHECK") === "1"
        repeat: true
        property int index: 0
        property var modes: ["dark", "light", "amoled"]
        property var scales: [100, 140]
        onTriggered: {
            if (index > 0) {
                if (String(DC.Style.surface) !== String(Qt.color(paletteTheme.colors.surface)) ||
                    String(DC.Style.onSurface) !== String(Qt.color(paletteTheme.colors.on_surface)) ||
                    String(DC.Style.onPrimary) !== String(bridge.onPrimary) ||
                    String(DC.Style.onSecondaryContainer) !== String(bridge.onSecondaryContainer) ||
                    String(bridge.onPrimary) !== String(Qt.color(paletteTheme.colors.on_primary)) ||
                    DC.Style.motionScale !== (prefs.reduceMotion ? 0 : 1) ||
                    DC.Style.fontSizeMedium !== bridge.fontSizeMedium ||
                    DC.Style.fontSizeDisplay !== bridge.fontSizeDisplay ||
                    DC.Style.spacingM !== bridge.spacingM ||
                    DC.Style.cornerRadiusM !== bridge.cornerRadius ||
                    DC.Style.densityLevel !== bridge.densityLevel ||
                    Math.abs(viewport.width * viewport.factor - window.width) > 0.1 ||
                    Math.abs(viewport.height * viewport.factor - window.height) > 0.1 ||
                    (prefs.uiScalePercent === 140 && viewport.factor <= Viewport.scale(window.width, window.height, 100))) {
                    console.warn("DUX_THEME_FAIL", prefs.appearance)
                    Qt.quit()
                    return
                }
            }
            if (index < modes.length * scales.length) {
                prefs.appearance = modes[Math.floor(index / scales.length)]
                prefs.uiScalePercent = scales[index % scales.length]
                index++
            }
            else if (!prefs.reduceMotion) {
                prefs.reduceMotion = true
            } else {
                console.warn("DUX_THEME_OK")
                Qt.quit()
            }
        }
    }
}
