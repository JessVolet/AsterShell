pragma ComponentBehavior: Bound
import QtQuick

Item {
    id: unlock
    required property var ink
    required property var wallpaperInk
    required property string mode
    property int step: 0
    readonly property var sequence: ["←","↑","→","↓"]
    signal completed()
    function reset() { step = 0 }
    function press(symbol) {
        if (mode !== "buttons") return
        if (symbol === sequence[step]) {
            step++
            if (step === sequence.length) { step = 0; completed() }
        } else step = symbol === sequence[0] ? 1 : 0
    }
    onModeChanged: reset()
    Text {
        visible: unlock.mode === "swipe"
        anchors.centerIn: parent
        text: "Desliza hacia arriba para entrar"
        color: unlock.wallpaperInk.text
        style: Text.Outline; styleColor: Qt.alpha(unlock.wallpaperInk.scrim,0.65)
        font.pixelSize: 17; font.weight: Font.Medium
    }
    MouseArea {
        anchors.fill: parent
        visible: unlock.mode === "swipe"
        cursorShape: Qt.PointingHandCursor
        Accessible.name: "Entrar"; Accessible.role: Accessible.Button
        onClicked: unlock.completed()
    }
    Row {
        visible: unlock.mode === "buttons"
        anchors.centerIn: parent; spacing: 8
        Repeater {
            model: unlock.sequence
            delegate: Rectangle {
                id: key
                required property string modelData
                required property int index
                width: 48; height: 48; radius: 24
                color: key.index < unlock.step ? unlock.ink.accent : unlock.ink.soft
                Accessible.name: "Botón "+key.modelData; Accessible.role: Accessible.Button
                Text {
                    anchors.centerIn: parent; text: key.modelData
                    color: key.index < unlock.step ? unlock.ink.onAccent : unlock.ink.text
                    font.pixelSize: 22
                }
                MouseArea { anchors.fill: parent; onClicked: unlock.press(key.modelData) }
            }
        }
    }
}
