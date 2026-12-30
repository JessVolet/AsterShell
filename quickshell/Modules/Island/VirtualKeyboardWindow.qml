pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import "../../Services/Viewport.js" as Viewport
import "../../Services/Input/KeyboardLayout.js" as Layout

// A non-focusable layer keeps the destination text field focused.
PanelWindow {
    id: kb
    required property var theme
    required property var preferences
    property bool locked: false
    property bool open: false
    property bool shifted: false
    property int page: 0
    property int rowIndex: 0
    property int columnIndex: 0
    property bool moving: false
    property bool hasWtype: false
    property bool checked: false
    property string statusNote: ""
    property var queue: []
    property real positionX: 0.5
    property real positionY: 1
    property real oldX: 0.5
    property real oldY: 1
    readonly property bool reduceMotion: !!preferences && !!preferences.reduceMotion
    readonly property real uiScale: Viewport.scale(width, height, preferences ? preferences.uiScalePercent : 100)
    readonly property var rows: Layout.rows(page, shifted)
    readonly property real keyHeight: Math.max(32, Math.min(58, stage.height * 0.105))
    property real reveal: open ? 1 : 0
    Behavior on reveal { enabled: !kb.reduceMotion; NumberAnimation { duration: 190; easing.type: Easing.OutCubic } }

    function show() {
        if (locked) return
        try {
            const saved = JSON.parse(preferences.keyboardPosition || "{}")
            positionX = Number.isFinite(saved.x) ? Math.max(0, Math.min(1, saved.x)) : 0.5
            positionY = Number.isFinite(saved.y) ? Math.max(0, Math.min(1, saved.y)) : 1
        } catch (error) { positionX = 0.5; positionY = 1 }
        rowIndex = 0; columnIndex = 0; moving = false
        open = true
        if (!checkProc.running) checkProc.running = true
    }
    function hide() {
        open = false; moving = false; shifted = false; queue = []
        if (keyProc.running) keyProc.running = false
    }
    function toggle() { if (open) hide(); else show() }
    function savePosition() {
        if (preferences) preferences.keyboardPosition = JSON.stringify({x:positionX, y:positionY})
    }
    function setPosition(x, y) {
        positionX = Math.max(0, Math.min(1, x))
        positionY = Math.max(0, Math.min(1, y))
    }
    function beginMove() { oldX = positionX; oldY = positionY; moving = true }
    function finishMove(accept) {
        if (accept) savePosition()
        else setPosition(oldX, oldY)
        moving = false
    }
    function enqueue(args) {
        if (!checked || !hasWtype) {
            statusNote = checked ? "Instala wtype para escribir en la ventana activa." : "Comprobando wtype…"
            return
        }
        statusNote = ""
        queue = queue.concat([args])
        drain()
    }
    function drain() {
        if (keyProc.running || !queue.length) return
        const args = queue[0]
        queue = queue.slice(1)
        keyProc.command = ["sh", "-c",
            'if [ -x "$HOME/.local/bin/wtype" ]; then exec "$HOME/.local/bin/wtype" "$@"; fi; exec wtype "$@"',
            "wtype"].concat(args)
        keyProc.running = true
    }
    function setPage(p) {
        page = (p + 3) % 3
        shifted = false
        columnIndex = Math.min(columnIndex, rows[rowIndex].length - 1)
    }
    function activate(key) {
        if (!key) return
        if (key.text !== undefined) {
            enqueue(["--", key.text])
            if (shifted) shifted = false
            return
        }
        switch (key.action) {
        case "shift": shifted = !shifted; break
        case "page": setPage(page === 0 ? 1 : 0); break
        case "space": enqueue(["-k", "space"]); break
        case "backspace": enqueue(["-k", "BackSpace"]); break
        case "enter": enqueue(["-k", "Return"]); break
        }
    }
    function gamepadPress(code) {
        if (!open) return
        const directions = {BTN_DPAD_LEFT:[-1,0], BTN_DPAD_RIGHT:[1,0], BTN_DPAD_UP:[0,-1], BTN_DPAD_DOWN:[0,1]}
        const d = directions[code]
        if (moving) {
            if (d) setPosition(positionX + d[0]*0.06, positionY + d[1]*0.08)
            else if (code === "BTN_SOUTH") finishMove(true)
            else if (code === "BTN_EAST") finishMove(false)
            return
        }
        if (d) {
            const next = Layout.move(rows, rowIndex, columnIndex, d[0], d[1])
            rowIndex = next[0]; columnIndex = next[1]
        } else if (code === "BTN_SOUTH") activate(rows[rowIndex][columnIndex])
        else if (code === "BTN_EAST") hide()
        else if (code === "BTN_WEST") enqueue(["-k", "BackSpace"])
        else if (code === "BTN_NORTH") shifted = !shifted
        else if (code === "BTN_TL") setPage(page - 1)
        else if (code === "BTN_TR") setPage(page + 1)
        else if (code === "BTN_START") enqueue(["-k", "Return"])
        else if (code === "BTN_SELECT") beginMove()
    }
    onLockedChanged: if (locked) hide()

    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    visible: open || reveal > 0.01
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "aster-virtual-keyboard"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.exclusiveZone: -1
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    mask: Region { item: keyboardCard }

    Process {
        id: checkProc
        command: ["sh", "-c", 'command -v wtype >/dev/null 2>&1 || test -x "$HOME/.local/bin/wtype"']
        onExited: function(code) {
            kb.checked = true; kb.hasWtype = code === 0
            kb.statusNote = kb.hasWtype ? "" : "Instala wtype para escribir en la ventana activa."
        }
    }
    Process {
        id: keyProc
        onExited: function(code) {
            if (code !== 0 && kb.open) kb.statusNote = "No se pudo enviar la tecla (wtype)."
            Qt.callLater(kb.drain)
        }
    }
    IpcHandler {
        target: "virtualKeyboard"
        function show(): void { kb.show() }
        function hide(): void { kb.hide() }
        function toggle(): void { kb.toggle() }
    }

    Item {
        id: stage
        width: kb.width / Math.max(0.1, kb.uiScale)
        height: kb.height / Math.max(0.1, kb.uiScale)
        scale: kb.uiScale
        transformOrigin: Item.TopLeft
        Item {
            id: keyboardCard
            width: Math.min(950, stage.width * 0.88)
            height: body.implicitHeight + 24
            x: 4 + kb.positionX * Math.max(0, stage.width - width - 8)
            y: 4 + kb.positionY * Math.max(0, stage.height - height - 8) + (1-kb.reveal)*height
            opacity: kb.reveal
            Rectangle {
                anchors.fill: parent
                radius: 22
                color: Qt.alpha(kb.theme.colors.surface, 0.98)
                border.color: kb.theme.colors.outline_variant
                border.width: 1
            }
            Column {
                id: body
                x: 12; y: 12; width: parent.width - 24; spacing: 6
                Rectangle {
                    width: parent.width; height: 40; radius: 12
                    color: kb.theme.colors.surface_container_high
                    Text {
                        anchors.left: parent.left; anchors.leftMargin: 12
                        anchors.right: pages.left; anchors.rightMargin: 8
                        anchors.verticalCenter: parent.verticalCenter
                        text: kb.moving ? "Mover · A confirmar · B cancelar" : "⠿  Teclado · Arrastra para mover"
                        color: kb.theme.colors.on_surface
                        font.pixelSize: 15
                        elide: Text.ElideRight
                    }
                    MouseArea {
                        id: handle
                        anchors.fill: parent
                        property real offsetX: 0
                        property real offsetY: 0
                        onPressed: function(mouse) {
                            const p = mapToItem(stage, mouse.x, mouse.y)
                            offsetX = p.x - keyboardCard.x; offsetY = p.y - keyboardCard.y
                        }
                        onPositionChanged: function(mouse) {
                            if (!pressed) return
                            const p = mapToItem(stage, mouse.x, mouse.y)
                            kb.setPosition((p.x-offsetX-4)/Math.max(1, stage.width-keyboardCard.width-8),
                                           (p.y-offsetY-4)/Math.max(1, stage.height-keyboardCard.height-8))
                        }
                        onReleased: kb.savePosition()
                    }
                    Row {
                        id: pages
                        anchors.right: parent.right; anchors.rightMargin: 4
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 4
                        Repeater {
                            model: ["ABC", "123", "Áé", "✕"]
                            delegate: Rectangle {
                                id: pageButton
                                required property string modelData
                                required property int index
                                width: 42; height: 32; radius: 9
                                color: kb.page === index ? kb.theme.colors.primary_container : kb.theme.colors.surface
                                Text {
                                    anchors.centerIn: parent; text: pageButton.modelData
                                    color: kb.page === pageButton.index ? kb.theme.colors.on_primary_container : kb.theme.colors.on_surface
                                    font.pixelSize: 13
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    onClicked: { if (pageButton.index === 3) kb.hide(); else kb.setPage(pageButton.index) }
                                }
                            }
                        }
                    }
                }
                Repeater {
                    model: kb.rows.length
                    delegate: Item {
                        id: keyRow
                        required property int index
                        readonly property var keys: kb.rows[index]
                        readonly property real totalWeight: keys.reduce(function(sum, key) { return sum + key.weight }, 0)
                        width: body.width; height: kb.keyHeight
                        Repeater {
                            model: keyRow.keys.length
                            delegate: Item {
                                id: cap
                                required property int index
                                readonly property var key: keyRow.keys[index]
                                readonly property bool selected: kb.rowIndex === keyRow.index && kb.columnIndex === index
                                readonly property real before: keyRow.keys.slice(0,index).reduce(function(sum,k) { return sum+k.weight }, 0)
                                x: keyRow.width * before / keyRow.totalWeight + 2
                                width: keyRow.width * key.weight / keyRow.totalWeight - 4
                                height: keyRow.height
                                Rectangle {
                                    anchors.fill: parent; radius: 12
                                    color: cap.selected || (cap.key.action === "shift" && kb.shifted) ? kb.theme.colors.primary_container : kb.theme.colors.surface_container_high
                                    border.width: cap.selected ? 2 : 0
                                    border.color: kb.theme.colors.primary
                                }
                                Text {
                                    anchors.centerIn: parent
                                    text: cap.key.label
                                    color: cap.selected || (cap.key.action === "shift" && kb.shifted) ? kb.theme.colors.on_primary_container : kb.theme.colors.on_surface
                                    font.pixelSize: cap.key.label.length > 2 ? 15 : 20
                                    font.weight: Font.DemiBold
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    onClicked: { kb.rowIndex = keyRow.index; kb.columnIndex = cap.index; kb.activate(cap.key) }
                                    onPressAndHold: if (cap.key.action === "backspace") kb.activate(cap.key)
                                }
                            }
                        }
                    }
                }
                Text {
                    width: parent.width
                    text: kb.statusNote || "✥ Navegar   ·   A Escribir   ·   X Borrar   ·   Y Mayúsculas   ·   LB/RB Página   ·   Select Mover   ·   B Cerrar"
                    color: kb.statusNote ? kb.theme.colors.error : kb.theme.colors.on_surface
                    font.pixelSize: 13
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.Wrap
                }
            }
        }
    }
}
