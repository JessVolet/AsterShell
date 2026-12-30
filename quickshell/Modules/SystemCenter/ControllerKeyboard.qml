pragma ComponentBehavior: Bound
import QtQuick
import "../../Services/Input/KeyboardLayout.js" as Layout

// Shared editor for shell forms, including the secure lock screen.
Item {
    id: keyboard
    required property var theme
    property var target: null
    property string value: ""
    property bool secret: false
    property bool shifted: false
    property int page: 0
    property int row: 0
    property int col: 0
    property int cursor: 0
    property bool moving: false
    property real posX: 0.5
    property real posY: 0.5
    property real previousX: 0.5
    property real previousY: 0.5
    readonly property var rows: Layout.rows(page, shifted)
    readonly property real keyHeight: Math.max(26, Math.min(54, (height-150)/4 - 6))
    signal closed()
    visible: false

    function open(field, initial, hidden) {
        target = field; value = initial || ""; secret = !!hidden
        cursor = value.length; shifted = false; page = 0
        row = 0; col = 0; moving = false
        visible = true
        forceActiveFocus()
    }
    function close(commit) {
        const field = target
        if (commit && field && typeof field.applyVirtualText === "function") field.applyVirtualText(value)
        value = ""; cursor = 0; target = null; secret = false; moving = false
        visible = false
        closed()
    }
    function insertText(s) {
        value = value.slice(0,cursor) + s + value.slice(cursor)
        cursor += s.length
    }
    function erase() {
        if (!cursor) return
        const previous = Array.from(value.slice(0,cursor)).pop() || ""
        value = value.slice(0,cursor-previous.length) + value.slice(cursor)
        cursor -= previous.length
    }
    function stepCursor(direction) {
        const part = direction < 0 ? Array.from(value.slice(0,cursor)).pop() : Array.from(value.slice(cursor))[0]
        if (part) cursor += direction * part.length
    }
    function changePage(p) {
        page = (p+3)%3; shifted = false
        col = Math.min(col,rows[row].length-1)
    }
    function press(r,c) {
        const key = rows[r][c]
        if (!key) return
        if (key.text !== undefined) { insertText(key.text); if (shifted) shifted = false; return }
        switch (key.action) {
        case "shift": shifted = !shifted; break
        case "page": changePage(page === 0 ? 1 : 0); break
        case "space": insertText(" "); break
        case "backspace": erase(); break
        case "enter": close(true); break
        }
    }
    function startMove() { previousX=posX; previousY=posY; moving=true }
    function endMove(accept) {
        if (!accept) { posX=previousX; posY=previousY }
        moving=false
    }
    function position(x,y) {
        posX=Math.max(0,Math.min(1,x)); posY=Math.max(0,Math.min(1,y))
    }
    function gamepadPress(code) {
        const directions={BTN_DPAD_LEFT:[-1,0],BTN_DPAD_RIGHT:[1,0],BTN_DPAD_UP:[0,-1],BTN_DPAD_DOWN:[0,1]}
        const d=directions[code]
        if (moving) {
            if (d) position(posX+d[0]*0.08,posY+d[1]*0.1)
            else if (code === "BTN_SOUTH") endMove(true)
            else if (code === "BTN_EAST") endMove(false)
            return
        }
        if (d) {
            const next=Layout.move(rows,row,col,d[0],d[1])
            row=next[0]; col=next[1]
        } else if (code === "BTN_SOUTH") press(row,col)
        else if (code === "BTN_EAST") close(false)
        else if (code === "BTN_WEST") erase()
        else if (code === "BTN_NORTH") shifted=!shifted
        else if (code === "BTN_TL") changePage(page-1)
        else if (code === "BTN_TR") changePage(page+1)
        else if (code === "BTN_START") close(true)
        else if (code === "BTN_SELECT") startMove()
    }
    Keys.onPressed: function(event) {
        if (event.key === Qt.Key_Escape) { if (moving) endMove(false); else close(false) }
        else if (event.key === Qt.Key_Backspace) erase()
        else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) close(true)
        else if (event.key === Qt.Key_Left) stepCursor(-1)
        else if (event.key === Qt.Key_Right) stepCursor(1)
        else if (event.text && event.text.length && !event.text.match(/[\x00-\x1f]/)) insertText(event.text)
        else return
        event.accepted=true
    }

    Rectangle {
        anchors.fill: parent
        color: Qt.alpha(keyboard.theme.colors.scrim,0.62)
        MouseArea { anchors.fill: parent }
    }
    Rectangle {
        id: panel
        width: Math.min(950,Math.max(1,keyboard.width*0.90))
        height: content.implicitHeight+24
        x: 12 + keyboard.posX*Math.max(0,keyboard.width-width-24)
        y: 12 + keyboard.posY*Math.max(0,keyboard.height-height-24)
        radius: 22
        color: keyboard.theme.colors.surface
        border.color: keyboard.theme.colors.outline_variant
        MouseArea { anchors.fill: parent }
        Column {
            id: content
            x: 12; y: 12; width: parent.width-24; spacing: 6
            Rectangle {
                width: parent.width; height: 38; radius: 12
                color: keyboard.theme.colors.surface_container_high
                Text {
                    anchors.left: parent.left; anchors.leftMargin: 12
                    anchors.right: parent.right; anchors.rightMargin: 150
                    anchors.verticalCenter: parent.verticalCenter
                    text: keyboard.moving ? "Mover · Cruceta · A confirmar · B cancelar" : "Teclado · Arrastra para mover"
                    color: keyboard.theme.colors.on_surface
                    font.pixelSize: 15
                    elide: Text.ElideRight
                }
                MouseArea {
                    anchors.fill: parent
                    property real offsetX: 0
                    property real offsetY: 0
                    onPressed: function(mouse) {
                        const p=mapToItem(keyboard,mouse.x,mouse.y)
                        offsetX=p.x-panel.x; offsetY=p.y-panel.y
                    }
                    onPositionChanged: function(mouse) {
                        if (!pressed) return
                        const p=mapToItem(keyboard,mouse.x,mouse.y)
                        keyboard.position((p.x-offsetX-12)/Math.max(1,keyboard.width-panel.width-24),
                                          (p.y-offsetY-12)/Math.max(1,keyboard.height-panel.height-24))
                    }
                }
                Row {
                    anchors.right: parent.right; anchors.rightMargin: 4
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 4
                    Repeater {
                        model: ["ABC", "123", "Áé"]
                        delegate: Rectangle {
                            id: pageButton
                            required property string modelData
                            required property int index
                            width: 42; height: 30; radius: 8
                            color: keyboard.page === index ? keyboard.theme.colors.primary_container : keyboard.theme.colors.surface
                            Text {
                                anchors.centerIn: parent; text: pageButton.modelData
                                color: keyboard.page === pageButton.index ? keyboard.theme.colors.on_primary_container : keyboard.theme.colors.on_surface
                                font.pixelSize: 13
                            }
                            MouseArea {
                                anchors.fill: parent
                                onClicked: keyboard.changePage(pageButton.index)
                            }
                        }
                    }
                }
            }
            Row {
                width: parent.width; height: 44; spacing: 6
                Rectangle {
                    width: Math.max(1,parent.width-232); height: parent.height; radius: 10
                    color: keyboard.theme.colors.surface_container_high
                    Text {
                        anchors.fill: parent; anchors.margins: 8
                        verticalAlignment: Text.AlignVCenter
                        text: keyboard.secret ? "•".repeat(keyboard.value.length) :
                            keyboard.value.slice(0,keyboard.cursor)+"│"+keyboard.value.slice(keyboard.cursor)
                        color: keyboard.theme.colors.on_surface
                        font.pixelSize: 18; elide: Text.ElideLeft
                    }
                }
                Repeater {
                    model: ["←","→","Cancelar","Aceptar"]
                    delegate: Rectangle {
                        id: toolbarKey
                        required property string modelData
                        width: modelData.length > 2 ? 76 : 32
                        height: 44; radius: 10
                        color: modelData === "Aceptar" ? keyboard.theme.colors.primary_container : keyboard.theme.colors.surface_container_high
                        Text {
                            anchors.centerIn: parent; text: toolbarKey.modelData
                            color: toolbarKey.modelData === "Aceptar" ? keyboard.theme.colors.on_primary_container : keyboard.theme.colors.on_surface
                            font.pixelSize: 14
                        }
                        MouseArea {
                            anchors.fill: parent
                            onClicked: {
                                if (toolbarKey.modelData === "Cancelar") keyboard.close(false)
                                else if (toolbarKey.modelData === "Aceptar") keyboard.close(true)
                                else keyboard.stepCursor(toolbarKey.modelData === "←" ? -1 : 1)
                            }
                        }
                    }
                }
            }
            Repeater {
                model: keyboard.rows.length
                delegate: Item {
                    id: keyRow
                    required property int index
                    readonly property var keys: keyboard.rows[index]
                    readonly property real total: keys.reduce(function(s,k) { return s+k.weight },0)
                    width: content.width; height: keyboard.keyHeight
                    Repeater {
                        model: keyRow.keys.length
                        delegate: Item {
                            id: keyCap
                            required property int index
                            readonly property var key: keyRow.keys[index]
                            readonly property bool selected: keyboard.row === keyRow.index && keyboard.col === index
                            readonly property real before: keyRow.keys.slice(0,index).reduce(function(s,k) { return s+k.weight },0)
                            x: keyRow.width*before/keyRow.total+2
                            width: keyRow.width*key.weight/keyRow.total-4
                            height: keyRow.height
                            Rectangle {
                                anchors.fill: parent; radius: 10
                                color: keyCap.selected || (keyCap.key.action === "shift" && keyboard.shifted)
                                    ? keyboard.theme.colors.primary_container : keyboard.theme.colors.surface_container_high
                                border.width: keyCap.selected ? 2 : 0
                                border.color: keyboard.theme.colors.primary
                            }
                            Text {
                                anchors.centerIn: parent; text: keyCap.key.label
                                color: keyCap.selected || (keyCap.key.action === "shift" && keyboard.shifted)
                                    ? keyboard.theme.colors.on_primary_container : keyboard.theme.colors.on_surface
                                font.pixelSize: keyCap.key.label.length > 2 ? 14 : 20
                                font.weight: Font.DemiBold
                            }
                            MouseArea {
                                anchors.fill: parent
                                onClicked: { keyboard.row=keyRow.index; keyboard.col=keyCap.index; keyboard.press(keyRow.index,keyCap.index) }
                            }
                        }
                    }
                }
            }
            Text {
                width: parent.width
                text: "Cruceta Navegar  ·  A Escribir  ·  X Borrar  ·  Y Mayús  ·  LB/RB Página  ·  Select Mover  ·  Start Aceptar  ·  B Cancelar"
                color: keyboard.theme.colors.on_surface_variant
                font.pixelSize: 12; wrapMode: Text.Wrap
                horizontalAlignment: Text.AlignHCenter
            }
        }
    }
}
