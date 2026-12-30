pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import qs.DCommon.Common
import qs.DCommon.Widgets as Dux
import "../../Widgets"

Item {
    id: tile
    required property var theme
    required property var entry
    property var frameSettings: ({})
    property Item xrayBackdrop
    property Item surfaceBackdrop
    property bool compact: false
    property bool reduceMotion: false
    signal triggered()
    readonly property bool gamepadFocusable: enabled
    readonly property bool interactiveHot: stateLayer.hovered || tile.activeFocus
    function gamepadActivate() {
        if (!enabled) return
        if (!reduceMotion) stateLayer.pressRipple(tile.width * 0.5, tile.height * 0.5)
        triggered()
    }
    implicitWidth: compact ? 260 : 150
    implicitHeight: compact ? 66 : 128
    Accessible.name: entry.name || entry.id
    Accessible.role: Accessible.Button

    SurfaceCard {
        anchors.fill: parent
        theme: tile.theme
        settings: tile.frameSettings
        element: ({type: "software-tile", parentType: "software"})
        outlined: false
        xrayBackdrop: tile.xrayBackdrop
        surfaceBackdrop: tile.surfaceBackdrop
        cornerRadius: 20
    }

    Dux.StateLayer {
        id: stateLayer
        anchors.fill: parent
        z: 1
        disabled: !tile.enabled
        hovered: containsMouse
        focused: tile.activeFocus
        stateColor: tile.theme.colors.primary
        cornerRadius: 20
        enableRipple: !tile.reduceMotion && Style.enableRippleEffects
        enabledCursorShape: Qt.PointingHandCursor
        onClicked: {
            tile.forceActiveFocus()
            tile.triggered()
        }
    }

    Loader {
        anchors.fill: parent
        active: tile.activeFocus
        z: 3
        sourceComponent: FocusCorners {
            color: tile.theme.colors.primary
            active: true
            reduceMotion: tile.reduceMotion
            cornerRadius: 18
            armLength: 24
            strokeWidth: 3
        }
    }

    // Vector-only M3 shape behind the icon so motion never scales or rasterizes text.
    Dux.DMaterialShape {
        id: iconBadgeShape
        anchors.centerIn: iconBox
        width: iconBox.width + (tile.compact ? 10 : 18)
        height: width
        shape: tile.compact ? "cookie4" : "cookie9"
        color: tile.theme.colors.primary
        opacity: tile.interactiveHot ? 0.18 : 0.08
        scale: stateLayer.isPressed ? 0.90 : (tile.interactiveHot ? 1.08 : 1.0)
        rotation: tile.interactiveHot ? 14 : 0
        respectThemeShape: false

        Behavior on opacity {
            enabled: !tile.reduceMotion
            NumberAnimation {
                duration: 180
                easing.type: Easing.OutCubic
            }
        }
        Behavior on scale {
            enabled: !tile.reduceMotion
            NumberAnimation {
                duration: 280
                easing.type: Easing.OutBack
                easing.overshoot: 1.4
            }
        }
        Behavior on rotation {
            enabled: !tile.reduceMotion
            NumberAnimation {
                duration: 320
                easing.type: Easing.OutCubic
            }
        }
    }

    Item {
        id: iconBox
        x: tile.compact ? 12 : (tile.width - 58) / 2
        y: tile.compact ? (tile.height - 42) / 2 : 20
        width: tile.compact ? 42 : 58
        height: width
        z: 2
        Image {
            id: iconImage
            anchors.fill: parent
            source: tile.entry.icon || (tile.entry.id ? (Quickshell.iconPath(tile.entry.id, "application-x-executable") || "") : "")
            fillMode: Image.PreserveAspectFit
            asynchronous: true
            sourceSize.width: 84
            sourceSize.height: 84
            visible: status === Image.Ready
        }
        Glyph {
            anchors.fill: parent
            visible: iconImage.status !== Image.Ready
            name: "system.apps"
            tint: tile.theme.colors.on_surface_variant
        }
    }
    Text {
        z: 2
        x: tile.compact ? 66 : 8
        y: tile.compact ? 10 : 86
        width: tile.width - x - 8
        height: tile.compact ? 26 : 44
        text: tile.entry.name || tile.entry.id
        color: tile.theme.colors.on_surface
        font.pixelSize: tile.compact ? 17 : 16
        font.weight: Font.DemiBold
        horizontalAlignment: tile.compact ? Text.AlignLeft : Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
    }
    Text {
        z: 2
        visible: tile.compact
        x: 66; y: 35; width: tile.width - 76
        text: tile.entry.summary || [tile.entry.version, tile.entry.remote].filter(Boolean).join(" · ")
        elide: Text.ElideRight
        color: tile.theme.colors.on_surface_variant
        font.pixelSize: 13
    }
    Keys.onReturnPressed: tile.gamepadActivate()
}
