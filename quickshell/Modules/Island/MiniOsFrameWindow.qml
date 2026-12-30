pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Shapes
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import "../../Services/Viewport.js" as Viewport
import "../../Services/SurfaceColors.js" as Surfaces
import "../../Widgets"

// Click-through rounded OS perimeter Frame shown outside the Aster Shell
// launcher, using the same OddEvenFill cutout silhouette as FrameSurface.
// Four slim edge PanelWindows reserve Wayland exclusiveZone matching the
// logical border thickness so tiled apps sit cleanly inside the frame.
PanelWindow {
    id: miniFrame

    required property var theme
    required property var preferences
    property var frameSettings: ({})
    property bool launcherFocused: false
    property bool locked: false
    property bool userEnabled: true
    property real borderThickness: 8
    property real frameOpacity: 1.0
    property url wallpaperUrl
    property color wallpaperBaseColor: "transparent"
    property real cornerRadius: 24
    property real islandProgress: 0
    property rect islandRect: Qt.rect(0, 0, 0, 0)
    property real actionsProgress: 0
    property rect actionsRect: Qt.rect(0, 0, 0, 0)

    readonly property bool active: userEnabled && !locked
    readonly property bool drawSurface: active && !launcherFocused
    readonly property bool reduceMotion: !!preferences && !!preferences.reduceMotion
    readonly property real uiScale: Viewport.scale(width, height, preferences ? preferences.uiScalePercent : 100)
    readonly property int edgeZone: drawSurface ? Math.max(0, Math.round(borderThickness * uiScale)) : 0
    readonly property real effectiveOpacity: {
        const settingOpacity = miniFrame.frameSettings && typeof miniFrame.frameSettings.frameOpacity === "number"
            ? (miniFrame.frameSettings.frameOpacity / 100)
            : miniFrame.frameOpacity
        return Math.max(0, Math.min(1, settingOpacity))
    }
    property real frameFade: drawSurface ? 1 : 0
    Behavior on frameFade {
        enabled: !miniFrame.reduceMotion
        NumberAnimation { duration: 300; easing.type: Easing.OutQuint }
    }
    readonly property color frameColor: Qt.alpha(
        Surfaces.frame(miniFrame.theme, miniFrame.frameSettings),
        miniFrame.effectiveOpacity
    )

    function cutoutPath(w, h, inset, radius) {
        if (w <= 0 || h <= 0) return ""
        const l = Math.max(0, inset)
        const t = Math.max(0, inset)
        const r = Math.max(l, w - inset)
        const b = Math.max(t, h - inset)
        const q = Math.max(0, Math.min(radius, (r - l) * 0.5, (b - t) * 0.5))
        const k = 0.55228475
        const outer = "M 0 0 H " + w + " V " + h + " H 0 Z"
        const inner = " M " + (l + q) + " " + t
            + " L " + (r - q) + " " + t
            + " C " + (r - q + q * k) + " " + t + " " + r + " " + (t + q - q * k) + " " + r + " " + (t + q)
            + " L " + r + " " + (b - q)
            + " C " + r + " " + (b - q + q * k) + " " + (r - q + q * k) + " " + b + " " + (r - q) + " " + b
            + " L " + (l + q) + " " + b
            + " C " + (l + q - q * k) + " " + b + " " + l + " " + (b - q + q * k) + " " + l + " " + (b - q)
            + " L " + l + " " + (t + q)
            + " C " + l + " " + (t + q - q * k) + " " + (l + q - q * k) + " " + t + " " + (l + q) + " " + t
            + " Z"
        return outer + inner
    }

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    color: "transparent"
    visible: drawSurface || frameFade > 0.01
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "aster-mini-frame"
    // Stay permanently on WlrLayer.Top: changing layer mid-animation forces
    // a Wayland surface remap that swallows the animation frames.
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.exclusiveZone: -1
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    // Completely click-through: never blocks games, apps, or V-Action gestures.
    mask: Region {}

    // Reserve space on all 4 edges so apps tile cleanly inside the frame.
    PanelWindow {
        visible: miniFrame.edgeZone > 0
        anchors { top: true; left: true; right: true }
        implicitHeight: Math.max(1, miniFrame.edgeZone)
        color: "transparent"
        WlrLayershell.namespace: "aster-mini-frame-top"
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.exclusiveZone: miniFrame.edgeZone
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        mask: Region {}
    }
    PanelWindow {
        visible: miniFrame.edgeZone > 0
        anchors { bottom: true; left: true; right: true }
        implicitHeight: Math.max(1, miniFrame.edgeZone)
        color: "transparent"
        WlrLayershell.namespace: "aster-mini-frame-bottom"
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.exclusiveZone: miniFrame.edgeZone
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        mask: Region {}
    }
    PanelWindow {
        visible: miniFrame.edgeZone > 0
        anchors { left: true; top: true; bottom: true }
        implicitWidth: Math.max(1, miniFrame.edgeZone)
        color: "transparent"
        WlrLayershell.namespace: "aster-mini-frame-left"
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.exclusiveZone: miniFrame.edgeZone
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        mask: Region {}
    }
    PanelWindow {
        visible: miniFrame.edgeZone > 0
        anchors { right: true; top: true; bottom: true }
        implicitWidth: Math.max(1, miniFrame.edgeZone)
        color: "transparent"
        WlrLayershell.namespace: "aster-mini-frame-right"
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.exclusiveZone: miniFrame.edgeZone
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        mask: Region {}
    }

    IpcHandler {
        target: "miniFrame"
        function toggle(): void { miniFrame.userEnabled = !miniFrame.userEnabled }
        function show(): void { miniFrame.userEnabled = true }
        function hide(): void { miniFrame.userEnabled = false }
    }

    Item {
        id: stage
        x: 0; y: 0
        width: miniFrame.width / Math.max(0.1, miniFrame.uiScale)
        height: miniFrame.height / Math.max(0.1, miniFrame.uiScale)
        scale: miniFrame.uiScale
        transformOrigin: Item.TopLeft
        opacity: miniFrame.frameFade

        // Match FrameSurface's wallpaper sampling and blur. Keep the source
        // in this window's scene graph so it works across Wayland surfaces.
        Item {
            id: wallpaperSource
            anchors.fill: parent
            visible: false
            WallpaperLayer {
                id: miniWallpaper
                anchors.fill: parent
                baseColor: miniFrame.wallpaperBaseColor
                baseUrl: miniFrame.wallpaperUrl
                reduceMotion: miniFrame.reduceMotion
            }
        }
        Shape {
            id: wallpaperMask
            anchors.fill: parent
            visible: false
            layer.enabled: true
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                fillRule: ShapePath.OddEvenFill
                strokeColor: "transparent"
                fillColor: "white"
                PathSvg {
                    path: miniFrame.cutoutPath(stage.width, stage.height,
                        miniFrame.borderThickness, miniFrame.cornerRadius)
                }
            }
        }
        MultiEffect {
            anchors.fill: parent
            visible: GraphicsInfo.api !== GraphicsInfo.Software && miniFrame.effectiveOpacity < 1
            source: miniWallpaper.rawSource
            blurEnabled: !!miniFrame.frameSettings && miniFrame.frameSettings.frameBlurRadius > 0
            blurMax: Math.max(2, miniFrame.frameSettings ? miniFrame.frameSettings.frameBlurRadius || 0 : 0)
            blur: 1
            autoPaddingEnabled: false
            maskEnabled: true
            maskSource: wallpaperMask
        }

        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                fillRule: ShapePath.OddEvenFill
                strokeColor: "transparent"
                strokeWidth: 0
                fillColor: miniFrame.frameColor
                PathSvg {
                    path: miniFrame.cutoutPath(
                        stage.width,
                        stage.height,
                        miniFrame.borderThickness,
                        miniFrame.cornerRadius
                    )
                }
            }
        // Connected top-right Dynamic Island silhouette fused into the frame.
        }
        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            visible: miniFrame.islandProgress > 0.01 && miniFrame.islandRect.width > 0
            opacity: Math.max(0, Math.min(1, miniFrame.islandProgress))
            transform: Translate { y: (1 - miniFrame.islandProgress) * -28 }
            ShapePath {
                strokeColor: "transparent"
                strokeWidth: 0
                fillColor: miniFrame.frameColor
                PathSvg {
                    path: {
                        const r = miniFrame.islandRect
                        const w = stage.width
                        const f = Math.max(0, miniFrame.borderThickness)
                        const pad = 8
                        const left = Math.max(f + 24, r.x - pad)
                        const bottom = r.y + r.height + pad
                        const q = Math.min(24, (w - left) * 0.4, Math.max(0, bottom - f) * 0.45)
                        const n = Math.min(16, Math.max(0, bottom - f) * 0.4)
                        const k = 0.55228475
                        return "M " + (left - n) + " " + f
                            + " C " + (left - n + n * k) + " " + f + " " + left + " " + (f + n - n * k) + " " + left + " " + (f + n)
                            + " L " + left + " " + (bottom - q)
                            + " C " + left + " " + (bottom - q + q * k) + " " + (left + q - q * k) + " " + bottom + " " + (left + q) + " " + bottom
                            + " L " + (w - f - n) + " " + bottom
                            + " C " + (w - f - n + n * k) + " " + bottom + " " + (w - f) + " " + (bottom + n - n * k) + " " + (w - f) + " " + (bottom + n)
                            + " L " + w + " " + (bottom + n)
                            + " L " + w + " 0"
                            + " L " + (left - n) + " 0 Z"
                    }
                }
            }
        }

        // Connected left-edge Window Actions silhouette fused into the frame.
        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            visible: miniFrame.actionsProgress > 0.01 && miniFrame.actionsRect.width > 0
            opacity: Math.max(0, Math.min(1, miniFrame.actionsProgress))
            transform: Translate { x: (1 - miniFrame.actionsProgress) * -32 }
            ShapePath {
                strokeColor: "transparent"
                strokeWidth: 0
                fillColor: miniFrame.frameColor
                PathSvg {
                    path: {
                        const r = miniFrame.actionsRect
                        const f = Math.max(0, miniFrame.borderThickness)
                        const right = r.x + r.width
                        const top = r.y
                        const bottom = r.y + r.height
                        const q = Math.min(26, (right - f) * 0.35, (bottom - top) * 0.25)
                        const n = Math.min(18, top - f, stage.height - f - bottom)
                        const k = 0.55228475
                        const fillet = Math.max(0, n)
                        return "M 0 " + (top - fillet)
                            + " L " + f + " " + (top - fillet)
                            + " C " + f + " " + (top - fillet + fillet * k) + " " + (f + fillet - fillet * k) + " " + top + " " + (f + fillet) + " " + top
                            + " L " + (right - q) + " " + top
                            + " C " + (right - q + q * k) + " " + top + " " + right + " " + (top + q - q * k) + " " + right + " " + (top + q)
                            + " L " + right + " " + (bottom - q)
                            + " C " + right + " " + (bottom - q + q * k) + " " + (right - q + q * k) + " " + bottom + " " + (right - q) + " " + bottom
                            + " L " + (f + fillet) + " " + bottom
                            + " C " + (f + fillet - fillet * k) + " " + bottom + " " + f + " " + (bottom + fillet - fillet * k) + " " + f + " " + (bottom + fillet)
                            + " L 0 " + (bottom + fillet) + " Z"
                    }
                }
            }
        }
    }
}
