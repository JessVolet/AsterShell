pragma ComponentBehavior: Bound
import QtQuick

Item {
    id: keyboard
    required property var theme
    property var target: null
    property string value: ""
    property bool secret: false
    property bool upper: false
    property bool symbols: false
    property int row: 0
    property int col: 0
    signal closed()
    readonly property var symbolRows: upper
        ? ["~" + String.fromCharCode(96,124,94,91,93,123,125,60,62),
           String.fromCharCode(34,39,92) + "€£¥°¿¡", "áéíóúüñÁÉÍÓÚ"]
        : ["1234567890", "@#$%&*-+(", "!?/:;_=)."]
    readonly property var rows: [
        (symbols ? symbolRows[0] : upper ? "QWERTYUIOP" : "qwertyuiop").split(""),
        (symbols ? symbolRows[1] : upper ? "ASDFGHJKL" : "asdfghjkl").split(""),
        (symbols ? symbolRows[2] : upper ? "ZXCVBNMÑÁÉÍÓÚ" : "zxcvbnmñáéíóú").split(""),
        ["Mayús","Símbolos","Espacio","Borrar","Aceptar","Cancelar"]
    ]
    visible: false
    onVisibleChanged: if (!visible && target) close(false)
    function open(field, initial, hidden) {
        target=field; value=initial || ""; secret=hidden; upper=false; symbols=false
        row=0; col=0; visible=true
        forceActiveFocus()
    }
    function close(commit) {
        const field=target
        if (commit && field && typeof field.applyVirtualText === "function") field.applyVirtualText(value)
        value=""; target=null; secret=false; visible=false; closed()
    }
    function move(dx,dy) {
        row=Math.max(0,Math.min(rows.length-1,row+dy))
        col=Math.max(0,Math.min(rows[row].length-1,col+dx))
    }
    function press(r,c) {
        const key=rows[r][c]
        if (r===3) {
            if (c===0) upper=!upper
            else if (c===1) { symbols=!symbols; upper=false; col=Math.min(col,rows[row].length-1) }
            else if (c===2) value+=" "
            else if (c===3) value=value.slice(0,-1)
            else close(c===4)
        } else {
            value+=key
            if (upper && !symbols) upper=false
        }
    }
    function gamepadPress(code) {
        if (code==="BTN_EAST") close(false)
        else if (code==="BTN_SOUTH") press(row,col)
        else if (code==="BTN_DPAD_LEFT") move(-1,0)
        else if (code==="BTN_DPAD_RIGHT") move(1,0)
        else if (code==="BTN_DPAD_UP") move(0,-1)
        else if (code==="BTN_DPAD_DOWN") move(0,1)
    }
    Keys.onPressed: function(event) {
        if (event.key===Qt.Key_Escape) close(false)
        else if (event.key===Qt.Key_Backspace) value=value.slice(0,-1)
        else if (event.key===Qt.Key_Left) move(-1,0)
        else if (event.key===Qt.Key_Right) move(1,0)
        else if (event.key===Qt.Key_Up) move(0,-1)
        else if (event.key===Qt.Key_Down) move(0,1)
        else if (event.key===Qt.Key_Return || event.key===Qt.Key_Enter) press(row,col)
        else if (event.text && event.text.length && !event.text.match(/[\x00-\x1f]/)) value+=event.text
        else return
        event.accepted=true
    }
    Rectangle {
        anchors.fill: parent; color: Qt.alpha(keyboard.theme.colors.scrim,0.72)
        MouseArea { anchors.fill: parent }
    }
    Rectangle {
        id: panel
        anchors.centerIn: parent
        width: Math.min(850,parent.width-32); height: Math.min(410,parent.height-24)
        radius: 28; color: keyboard.theme.colors.surface
        border.color: keyboard.theme.colors.outline_variant
        MouseArea { anchors.fill: parent }
        Text {
            x: 20; y: 14; text: "Escribir"
            color: keyboard.theme.colors.on_surface; font.pixelSize: 24; font.weight: Font.Bold
        }
        Rectangle {
            x: 20; y: 50; width: parent.width-40; height: 44; radius: 12
            color: keyboard.theme.colors.surface_container_high
            Text {
                anchors.fill: parent; anchors.margins: 10; verticalAlignment: Text.AlignVCenter
                text: keyboard.secret ? "•".repeat(keyboard.value.length) : keyboard.value
                color: keyboard.theme.colors.on_surface; font.pixelSize: 18; elide: Text.ElideLeft
            }
        }
        Column {
            x: 20; y: 106; width: parent.width-40
            spacing: 6
            Repeater {
                model: keyboard.rows
                delegate: Row {
                    id: keyRow
                    required property var modelData
                    required property int index
                    width: parent.width; spacing: 4
                    height: Math.max(25,(panel.height-126-18)/4)
                    Repeater {
                        model: keyRow.modelData
                        delegate: Rectangle {
                            id: keyButton
                            required property string modelData
                            required property int index
                            width: (keyRow.width-(keyRow.modelData.length-1)*4)/keyRow.modelData.length
                            height: keyRow.height; radius: 10
                            color: keyboard.row===keyRow.index && keyboard.col===index
                                ? keyboard.theme.colors.primary_container : keyboard.theme.colors.surface_container_high
                            border.width: keyboard.row===keyRow.index && keyboard.col===index ? 2 : 0
                            border.color: keyboard.theme.colors.primary
                            Text {
                                anchors.centerIn: parent; text: keyButton.modelData
                                color: keyboard.row===keyRow.index && keyboard.col===keyButton.index
                                    ? keyboard.theme.colors.on_primary_container : keyboard.theme.colors.on_surface
                                font.pixelSize: keyRow.index===3 ? 14 : 20
                                elide: Text.ElideRight
                            }
                            MouseArea {
                                anchors.fill: parent
                                onClicked: { keyboard.row=keyRow.index; keyboard.col=keyButton.index; keyboard.press(keyRow.index,keyButton.index) }
                            }
                        }
                    }
                }
            }
        }
    }
}
