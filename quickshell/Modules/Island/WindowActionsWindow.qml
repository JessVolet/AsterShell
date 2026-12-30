pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import qs.DCommon.Common
import qs.DCommon.Widgets as Dux
import "../../Services/Viewport.js" as Viewport
import "../../Widgets"

// Left-edge V-Action side panel showing the currently focused Niri window
// and quick window-management controls (fullscreen, maximize, resize, float, close).
// Hidden by default and completely disabled while the Aster Shell launcher is focused.
PanelWindow {
    id: panel

    required property var theme
    required property var preferences
    property bool launcherFocused: false
    property bool locked: false
    property bool miniFrameDocked: false
    property real miniFrameThickness: 8
    readonly property rect actionsRect: Qt.rect(sheet.x, sheet.y, sheet.width, sheet.height)

    property bool open: false
    property real dragProgress: 0
    property bool dragging: false
    property var focusedWin: null
    property string statusNote: ""

    readonly property bool isLauncherWindow: {
        if (launcherFocused) return true
        if (!focusedWin) return false
        const title = String(focusedWin.title || "")
        const appId = String(focusedWin.app_id || "")
        return title === "Aster Shell" || appId === "org.quickshell" || appId === "dev.aster.shell"
    }
    readonly property bool reduceMotion: !!preferences && !!preferences.reduceMotion
    readonly property real uiScale: Viewport.scale(width, height, preferences ? preferences.uiScalePercent : 100)
    readonly property bool enabledOutsideLauncher: !locked && !launcherFocused
    readonly property int panelWidth: Math.min(340, Math.max(250, stage.width * 0.28))

    property real revealProgress: open ? 1 : dragProgress
    Behavior on revealProgress {
        enabled: !panel.dragging && !panel.reduceMotion
        NumberAnimation { duration: 300; easing.type: Easing.OutQuint }
    }

    function refreshFocused() {
        if (!focusedProc.running) focusedProc.running = true
    }

    function showPanel() {
        if (locked || launcherFocused) return
        statusNote = ""
        refreshFocused()
        open = true
    }

    function hidePanel() {
        open = false
        dragProgress = 0
        dragging = false
    }

    function togglePanel() {
        if (open) hidePanel()
        else showPanel()
    }

    property var onKeyboardRequested: null

    function runNiriAction(args, closeAfter) {
        if (!focusedWin || panel.isLauncherWindow) return
        actionProc.command = ["niri", "msg", "action"].concat(args)
        actionProc.running = true
        if (closeAfter) hidePanel()
        else refreshTimer.restart()
    }

    onLauncherFocusedChanged: {
        if (launcherFocused && open) hidePanel()
    }

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    color: "transparent"
    visible: enabledOutsideLauncher || open || revealProgress > 0.01
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "aster-window-actions"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.exclusiveZone: -1
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

    mask: Region {
        item: panel.open ? fullMask : leftHandle
    }
    Item { id: fullMask; anchors.fill: parent }

    Process {
        id: focusedProc
        command: ["niri", "msg", "-j", "focused-window"]
        stdout: StdioCollector {
            onStreamFinished: {
                const raw = (text || "").trim()
                if (!raw || raw === "null") {
                    panel.focusedWin = null
                    return
                }
                try {
                    const parsed = JSON.parse(raw)
                    panel.focusedWin = parsed
                    if (panel.open && panel.isLauncherWindow) panel.hidePanel()
                } catch (e) {
                    panel.focusedWin = null
                }
            }
        }
    }

    Process {
        id: actionProc
        onExited: function(code) {
            if (code !== 0) panel.statusNote = "Niri rechazó la acción (" + code + ")"
            else panel.statusNote = ""
        }
    }
    Process {
        id: kbTrigger
        command: ["quickshell", "ipc", "-p", Quickshell.shellDir, "call", "virtualKeyboard", "toggle"]
    }

    Timer {
        id: refreshTimer
        interval: 180
        onTriggered: panel.refreshFocused()
    }

    IpcHandler {
        target: "windowActions"
        function show(): void { panel.showPanel() }
        function hide(): void { panel.hidePanel() }
        function toggle(): void { panel.togglePanel() }
    }

    component ActionRow: Item {
        id: rowItem
        required property string iconName
        required property string label
        property bool danger: false
        property bool activeState: false
        signal triggered()

        width: parent ? parent.width : 260
        height: 46
        enabled: !!panel.focusedWin && !panel.isLauncherWindow

        Rectangle {
            anchors.fill: parent
            radius: 14
            color: rowItem.danger
                ? panel.theme.colors.error_container
                : (rowItem.activeState ? panel.theme.colors.primary_container : panel.theme.colors.surface_container_high)
            opacity: rowItem.enabled ? 1 : 0.45
        }

        Dux.StateLayer {
            anchors.fill: parent
            disabled: !rowItem.enabled
            hovered: containsMouse
            stateColor: rowItem.danger ? panel.theme.colors.error : panel.theme.colors.primary
            cornerRadius: 14
            enableRipple: !panel.reduceMotion && Style.enableRippleEffects
            enabledCursorShape: Qt.PointingHandCursor
            onClicked: rowItem.triggered()
        }

        Row {
            anchors.fill: parent
            anchors.leftMargin: 14
            anchors.rightMargin: 14
            spacing: 12
            z: 2
            Glyph {
                anchors.verticalCenter: parent.verticalCenter
                width: 20; height: 20
                name: rowItem.iconName
                tint: rowItem.danger
                    ? panel.theme.colors.on_error_container
                    : (rowItem.activeState ? panel.theme.colors.on_primary_container : panel.theme.colors.primary)
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                width: Math.max(40, parent.width - 32)
                text: rowItem.label
                color: rowItem.danger
                    ? panel.theme.colors.on_error_container
                    : (rowItem.activeState ? panel.theme.colors.on_primary_container : panel.theme.colors.on_surface)
                font.pixelSize: 15
                font.weight: Font.DemiBold
                elide: Text.ElideRight
            }
        }
    }

    Item {
        id: stage
        x: 0; y: 0
        width: panel.width / Math.max(0.1, panel.uiScale)
        height: panel.height / Math.max(0.1, panel.uiScale)
        scale: panel.uiScale
        transformOrigin: Item.TopLeft

        // Left-edge pull handle (middle vertically).
        Item {
            id: leftHandle
            x: 0
            y: (stage.height - height) * 0.5
            width: 24
            height: 220
            z: 30
            visible: panel.enabledOutsideLauncher && !panel.open

            // Subtle pull indicator pill while dragging.
            Rectangle {
                anchors.left: parent.left
                anchors.leftMargin: 4
                anchors.verticalCenter: parent.verticalCenter
                width: 4
                height: 64 + panel.dragProgress * 36
                radius: 2
                color: Qt.alpha(panel.theme.colors.primary, 0.30 + panel.dragProgress * 0.70)
                opacity: panel.dragging ? 1 : 0.25
                Behavior on opacity {
                    enabled: !panel.reduceMotion
                    NumberAnimation { duration: 140 }
                }
            }

            DragHandler {
                target: null
                dragThreshold: 6
                acceptedDevices: PointerDevice.TouchScreen | PointerDevice.Mouse | PointerDevice.TouchPad
                onActiveChanged: {
                    if (active) {
                        panel.dragging = true
                    } else {
                        const shouldOpen = panel.dragProgress >= 0.35
                        panel.dragging = false
                        panel.dragProgress = 0
                        if (shouldOpen) panel.showPanel()
                    }
                }
                onTranslationChanged: {
                    const distance = Math.max(0, translation.x)
                    panel.dragProgress = Math.max(0, Math.min(1, distance / 80))
                }
            }
            TapHandler {
                acceptedDevices: PointerDevice.TouchScreen | PointerDevice.Mouse
                onTapped: panel.showPanel()
            }
        }

        // Scrim behind open side panel.
        Rectangle {
            anchors.fill: parent
            z: 10
            visible: panel.open || panel.revealProgress > 0.01
            color: Qt.alpha(panel.theme.colors.scrim, 0.28 * panel.revealProgress)
            MouseArea {
                anchors.fill: parent
                enabled: panel.open
                onClicked: panel.hidePanel()
            }
        }

        // Left side panel card.
        Item {
            id: sheet
            x: (panel.miniFrameDocked ? panel.miniFrameThickness : 16) - (1 - panel.revealProgress) * (width + 24)
            y: Math.max(16, (stage.height - height) * 0.5)
            width: panel.panelWidth
            height: Math.min(stage.height - 32, sheetCol.implicitHeight + 36)
            z: 20
            visible: panel.open || panel.revealProgress > 0.01
            opacity: panel.revealProgress

            MouseArea { anchors.fill: parent; enabled: panel.open }

            Rectangle {
                anchors.fill: parent
                radius: 24
                color: Qt.alpha(panel.theme.colors.surface, 0.96)
                border.width: panel.miniFrameDocked ? 0 : 1
                border.color: Qt.alpha(panel.theme.colors.outline_variant, 0.6)
            }

            Column {
                id: sheetCol
                x: 18; y: 18
                width: parent.width - 36
                spacing: 10

                Row {
                    width: parent.width
                    spacing: 10
                    Column {
                        width: parent.width - 42
                        spacing: 2
                        Text {
                            width: parent.width
                            text: panel.focusedWin && !panel.isLauncherWindow
                                ? (panel.focusedWin.title || panel.focusedWin.app_id || "Aplicación")
                                : "Sin ventana externa"
                            color: panel.theme.colors.on_surface
                            font.pixelSize: 18
                            font.weight: Font.Bold
                            elide: Text.ElideRight
                        }
                        Text {
                            width: parent.width
                            text: panel.focusedWin && !panel.isLauncherWindow
                                ? (panel.focusedWin.app_id || "")
                                : "Abre una app o juego"
                            color: panel.theme.colors.on_surface_variant
                            font.pixelSize: 13
                            elide: Text.ElideRight
                        }
                    }
                    Item {
                        width: 32; height: 32
                        Rectangle {
                            anchors.fill: parent
                            radius: 16
                            color: panel.theme.colors.surface_container_high
                        }
                        Dux.StateLayer {
                            anchors.fill: parent
                            hovered: containsMouse
                            stateColor: panel.theme.colors.primary
                            cornerRadius: 16
                            enableRipple: !panel.reduceMotion && Style.enableRippleEffects
                            enabledCursorShape: Qt.PointingHandCursor
                            onClicked: panel.hidePanel()
                        }
                        Glyph {
                            anchors.centerIn: parent
                            width: 16; height: 16
                            name: "close"
                            tint: panel.theme.colors.on_surface
                        }
                    }
                }

                // State pills (Fullscreen / Floating / Size)
                Flow {
                    width: parent.width
                    spacing: 6
                    visible: !!panel.focusedWin && !panel.isLauncherWindow
                    Rectangle {
                        visible: !!panel.focusedWin && !!panel.focusedWin.is_floating
                        radius: 10
                        color: panel.theme.colors.tertiary_container
                        implicitWidth: floatLbl.implicitWidth + 16
                        implicitHeight: 24
                        Text {
                            id: floatLbl
                            anchors.centerIn: parent
                            text: "Flotante"
                            color: panel.theme.colors.on_tertiary_container
                            font.pixelSize: 12; font.weight: Font.DemiBold
                        }
                    }
                    Rectangle {
                        visible: !!panel.focusedWin && !!panel.focusedWin.layout && !!panel.focusedWin.layout.window_size
                        radius: 10
                        color: panel.theme.colors.secondary_container
                        implicitWidth: sizeLbl.implicitWidth + 16
                        implicitHeight: 24
                        Text {
                            id: sizeLbl
                            anchors.centerIn: parent
                            text: panel.focusedWin && panel.focusedWin.layout && panel.focusedWin.layout.window_size
                                ? (panel.focusedWin.layout.window_size[0] + " × " + panel.focusedWin.layout.window_size[1])
                                : ""
                            color: panel.theme.colors.on_secondary_container
                            font.pixelSize: 12; font.weight: Font.DemiBold
                        }
                    }
                }

                Rectangle {
                    width: parent.width; height: 1
                    color: Qt.alpha(panel.theme.colors.outline_variant, 0.5)
                }

                ActionRow {
                    iconName: "fullscreen"
                    label: "Pantalla completa"
                    onTriggered: panel.runNiriAction(["fullscreen-window", "--id", String(panel.focusedWin.id)], true)
                }
                ActionRow {
                    iconName: "open_in_full"
                    label: "Maximizar / Restaurar"
                    onTriggered: panel.runNiriAction(["maximize-column"], false)
                }
                Row {
                    width: parent.width
                    spacing: 8
                    ActionRow {
                        width: (parent.width - 8) / 2
                        iconName: "remove"
                        label: "Reducir"
                        onTriggered: panel.runNiriAction(["set-column-width", "-10%"], false)
                    }
                    ActionRow {
                        width: (parent.width - 8) / 2
                        iconName: "add"
                        label: "Ampliar"
                        onTriggered: panel.runNiriAction(["set-column-width", "+10%"], false)
                    }
                }
                ActionRow {
                    iconName: "picture_in_picture"
                    label: panel.focusedWin && panel.focusedWin.is_floating ? "Acoplar ventana" : "Flotar ventana"
                    activeState: !!panel.focusedWin && !!panel.focusedWin.is_floating
                    onTriggered: panel.runNiriAction(["toggle-window-floating", "--id", String(panel.focusedWin.id)], false)
                }
                ActionRow {
                    iconName: "filter_center_focus"
                    label: "Centrar columna"
                    onTriggered: panel.runNiriAction(["center-column"], false)
                }
                ActionRow {
                    iconName: "keyboard"
                    label: "Teclado virtual"
                    onTriggered: {
                        panel.hidePanel()
                        kbTrigger.running = true
                    }
                }

                Rectangle {
                    width: parent.width; height: 1
                    color: Qt.alpha(panel.theme.colors.outline_variant, 0.5)
                }

                ActionRow {
                    iconName: "close"
                    label: "Cerrar aplicación"
                    danger: true
                    onTriggered: panel.runNiriAction(["close-window", "--id", String(panel.focusedWin.id)], true)
                }

                Text {
                    width: parent.width
                    visible: panel.statusNote.length > 0
                    text: panel.statusNote
                    color: panel.theme.colors.error
                    font.pixelSize: 12
                    wrapMode: Text.WordWrap
                }
            }
        }

        Item {
            anchors.fill: parent
            focus: panel.open
            Keys.onEscapePressed: panel.hidePanel()
        }
    }
}
