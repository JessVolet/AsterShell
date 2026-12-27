import QtQuick
import Quickshell
import Quickshell.Io
import "../Palette.js" as Palette
import "../DesignTokens.js" as Design

Item {
    id: theme
    visible: false
    property var materialColors: Palette.fallback()
    property string appearance: "dark"
    property string mode: "dark"
    readonly property var tokens: Design.tokens
    readonly property var presets: Palette.presets
    readonly property var colors: appearance === "amoled" ? Palette.amoled(materialColors) : materialColors
    readonly property color featureSurface: colors.primary
    readonly property color featureText: colors.on_primary
    readonly property var controlColors: ({
        accent: colors.primary, onAccent: colors.on_primary,
        surface: colors.surface, raised: colors.secondary_container,
        text: colors.on_surface, secondary: colors.on_surface_variant,
        outline: colors.outline_variant, glass: colors.surface_container,
        soft: colors.surface_container_high
    })
    // Overlay controls use the active scheme's surface and primary pair.
    // Keeping these roles paired preserves contrast in both light and dark modes.
    readonly property var overlayColors: ({
        accent: colors.primary, onAccent: colors.on_primary,
        surface: colors.surface,
        raised: colors.surface_container_high,
        text: colors.on_surface, secondary: colors.on_surface_variant,
        outline: colors.outline_variant,
        glass: Qt.alpha(colors.surface,0.94),
        soft: Qt.alpha(colors.surface_container_high,0.94)
    })
    // Lock controls use the active Material scheme in every appearance.
    readonly property var lockColors: ({
        surface: colors.surface_container,
        raised: colors.surface_container_high,
        text: colors.on_surface,
        secondary: colors.on_surface_variant,
        accent: colors.primary,
        onAccent: colors.on_primary,
        outline: Qt.alpha(colors.outline,0.40),
        glass: Qt.alpha(colors.surface_container,0.94),
        soft: Qt.alpha(colors.surface_container_high,0.94)
    })
    // Text placed directly on the wallpaper needs its own contrast treatment.
    readonly property var wallpaperColors: ({
        text: mode === "light" ? colors.inverse_on_surface : colors.on_surface,
        scrim: colors.scrim
    })
    readonly property color glassColor: Qt.alpha(
        appearance === "amoled" ? colors.surface :
        Qt.tint(colors.surface,Qt.alpha(colors.secondary_container,0.20)),
        appearance === "amoled" ? 0.96 : appearance === "light" ? 0.88 : 0.82)
    readonly property color frameColor: appearance === "light"
        ? Qt.tint(colors.primary_container, Qt.alpha(colors.primary, 0.18))
        : Qt.tint(colors.primary_container, Qt.alpha(colors.primary, 0.12))
    readonly property color canvasColor: appearance === "amoled" ? Palette.black
        : Qt.tint(colors.surface, Qt.alpha(colors.secondary_container, appearance === "light" ? 0.60 : 0.75))
    function apply(text) {
        try {
            var data = JSON.parse(text)
            if (!data.colors || !data.colors.surface || !data.colors.primary) return
            materialColors = data.colors
            mode = data.mode
        } catch (error) {
            console.warn("No se pudo leer la paleta de Matugen:", error)
        }
    }
    function reloadPalette() { userPaletteFile.reload() }
    FileView {
        id: paletteFile
        path: Qt.resolvedUrl("../../theme/active.json")
        blockLoading: true
        watchChanges: true
        onFileChanged: reload()
        onTextChanged: if (!userPaletteFile.text().length) theme.apply(text())
    }
    FileView {
        id: userPaletteFile
        path: Quickshell.statePath("palette.json")
        blockLoading: true
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
        onTextChanged: if (text().length) theme.apply(text())
    }
}
