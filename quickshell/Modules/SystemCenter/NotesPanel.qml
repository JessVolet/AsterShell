pragma ComponentBehavior: Bound
import QtQuick
import "../../Widgets"
import "../../Services/GamepadFocus.js" as Pad

Item {
    id: notes
    required property var theme
    required property string notesText
    required property real progress
    required property real originX
    required property real originY
    readonly property bool keyboardOpen: keyboard.visible
    signal edited(string value)
    signal closeRequested()
    function applyVirtualText(value) { notes.edited(value) }
    function gamepadPress(code) {
        if (keyboard.visible) { keyboard.gamepadPress(code); return }
        if (code === "BTN_EAST") closeRequested()
        else if (code === "BTN_SOUTH") Pad.activate(panel)
        else if (code === "BTN_DPAD_LEFT") Pad.move(panel, -1, 0)
        else if (code === "BTN_DPAD_RIGHT") Pad.move(panel, 1, 0)
        else if (code === "BTN_DPAD_UP") Pad.move(panel, 0, -1)
        else if (code === "BTN_DPAD_DOWN") Pad.move(panel, 0, 1)
    }
    Rectangle {
        anchors.fill: parent
        color: Qt.alpha(notes.theme.colors.scrim, 0.32 * notes.progress)
        MouseArea { anchors.fill: parent; onClicked: notes.closeRequested() }
    }
    MorphFrame {
        id: panel
        theme: notes.theme
        progress: notes.progress
        sourceRect: Qt.rect(notes.originX - 32, notes.originY - 28, 64, 56)
        destinationSize: Qt.size(Math.min(620, notes.width - 24), Math.min(350, notes.height - 24))
        MouseArea { anchors.fill: parent }
        Text {
            x: 28; y: 22
            text: "Notas"
            color: notes.theme.colors.on_surface
            font.pixelSize: 28
            font.weight: Font.DemiBold
        }
        Rectangle {
            x: 28; y: 76
            width: parent.width - 56
            height: Math.max(40, parent.height - 150)
            radius: 16
            color: notes.theme.colors.surface_container_high
            TextEdit {
                anchors.fill: parent
                anchors.margins: 14
                color: notes.theme.colors.on_surface
                font.pixelSize: 18
                wrapMode: TextEdit.Wrap
                text: notes.notesText
                selectByMouse: true
                onTextChanged: if (activeFocus) notes.edited(text)
            }
        }
        Row {
            anchors.left: parent.left
            anchors.leftMargin: 28
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 16
            spacing: 8
            ActionChip {
                theme: notes.theme
                label: "Escribir"
                onTriggered: keyboard.open(notes, notes.notesText, false)
            }
            ActionChip {
                theme: notes.theme
                label: "Cerrar"
                onTriggered: notes.closeRequested()
            }
        }
    }
    ControllerKeyboard {
        id: keyboard
        anchors.fill: parent
        z: 2
        theme: notes.theme
    }
}
