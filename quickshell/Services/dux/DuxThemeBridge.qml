import QtQuick
import qs.DCommon.Common as DC
import "../DesignTokens.js" as Design

QtObject {
    id: bridge
    required property var theme
    required property var preferences
    readonly property bool isLightMode: theme.mode === "light"
    readonly property bool reduceMotion: preferences.reduceMotion
    // The shell scales its logical viewport once. These tokens remain logical pixels.
    readonly property int densityLevel: Design.tokens.density
    readonly property real cornerRadius: Design.tokens.shape.control
    readonly property real spacingXXS: Design.tokens.space.hair
    readonly property real spacingXS: Design.tokens.space.xs
    readonly property real spacingS: Design.tokens.space.sm
    readonly property real spacingM: Design.tokens.space.md
    readonly property real spacingL: Design.tokens.space.lg
    readonly property real spacingXL: Design.tokens.space.xl
    readonly property real fontSizeXSmall: Design.tokens.type.tiny
    readonly property real fontSizeSmall: Design.tokens.type.small
    readonly property real fontSizeMedium: Design.tokens.type.label
    readonly property real fontSizeLarge: Design.tokens.type.body
    readonly property real fontSizeXLarge: Design.tokens.type.title
    readonly property real fontSizeXXLarge: Design.tokens.type.headline
    readonly property real fontSizeDisplay: Design.tokens.type.display
    readonly property real fontSizeDisplayLarge: Design.tokens.type.displayLarge
    readonly property color primary: theme.colors.primary
    readonly property color primaryText: theme.colors.on_primary
    property color onPrimary
    readonly property color primaryContainer: theme.colors.primary_container
    property color onPrimaryContainer
    readonly property color secondary: theme.colors.secondary || theme.colors.secondary_container
    readonly property color secondaryContainer: theme.colors.secondary_container
    property color onSecondaryContainer
    readonly property color tertiary: theme.colors.tertiary || theme.colors.tertiary_container
    readonly property color surface: theme.colors.surface
    readonly property color background: theme.colors.surface
    readonly property color surfaceText: theme.colors.on_surface
    property color onSurface
    readonly property color surfaceVariantText: theme.colors.on_surface_variant
    property color onSurfaceVariant
    readonly property color surfaceContainer: theme.colors.surface_container
    readonly property color surfaceContainerHigh: theme.colors.surface_container_high
    readonly property color outline: theme.colors.outline
    readonly property color outlineVariant: theme.colors.outline_variant
    readonly property color surfaceVariant: theme.colors.surface_variant
    readonly property color surfaceTint: theme.colors.surface_tint
    readonly property color surfaceContainerLowest: theme.colors.surface_container_lowest
    readonly property color surfaceContainerLow: theme.colors.surface_container_low
    readonly property color surfaceContainerHighest: theme.colors.surface_container_highest
    readonly property color surfaceBright: theme.colors.surface_bright
    readonly property color surfaceDim: theme.colors.surface_dim
    readonly property color inverseSurface: theme.colors.inverse_surface
    readonly property color inverseOnSurface: theme.colors.inverse_on_surface
    readonly property color error: theme.colors.error
    readonly property color errorContainer: theme.colors.error_container
    readonly property color tertiaryContainer: theme.colors.tertiary_container
    property color onError
    property color onErrorContainer
    property color onTertiaryContainer
    readonly property real motionScale: preferences.reduceMotion ? 0 : 1
    readonly property color buttonBg: theme.colors.primary
    readonly property color buttonText: theme.colors.on_primary

    // QML treats on-prefixed names as handlers in bindings. Bind roles explicitly.
    property list<QtObject> roleBindings: [
        Binding { target: bridge; property: "onPrimary"; value: bridge.theme.colors.on_primary },
        Binding { target: bridge; property: "onPrimaryContainer"; value: bridge.theme.colors.on_primary_container },
        Binding { target: bridge; property: "onSecondaryContainer"; value: bridge.theme.colors.on_secondary_container },
        Binding { target: bridge; property: "onSurface"; value: bridge.theme.colors.on_surface },
        Binding { target: bridge; property: "onSurfaceVariant"; value: bridge.theme.colors.on_surface_variant },
        Binding { target: bridge; property: "onError"; value: bridge.theme.colors.on_error },
        Binding { target: bridge; property: "onErrorContainer"; value: bridge.theme.colors.on_error_container },
        Binding { target: bridge; property: "onTertiaryContainer"; value: bridge.theme.colors.on_tertiary_container }
    ]
    Component.onCompleted: { const roles = roleBindings }

    // DCommon delegates spring selection to its theme when one is present.
    function springPreset(name) {
        const spec = DC.Style.springSpecs[name]
        if (!spec) return {stiffness: 380, damping: 31.2, mass: 1}
        const scale = name.endsWith("Spatial") ? (DC.Style.springDampingScales[DC.Style.springBounce] ?? 1) : 1
        return {stiffness: spec[0], damping: spec[1] * scale, mass: 1}
    }
}
