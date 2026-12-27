import QtQuick

Column {
    id: field
    required property var theme
    required property string label
    property alias text: input.text
    property int inputHints: Qt.ImhNone
    property int echoMode: TextInput.Normal
    readonly property bool gamepadFocusable: true
    function gamepadActivate() { input.forceActiveFocus() }
    spacing: 3
    Text { text: field.label; color: field.theme.colors.on_surface_variant; font.pixelSize: 14 }
    Rectangle {
        width: field.width; height: 40; radius: 12
        color: field.theme.colors.surface_container_high
        border.width: input.activeFocus ? 2 : 0
        border.color: field.theme.colors.primary
        TextInput {
            id: input
            anchors.fill: parent; anchors.margins: 10
            color: field.theme.colors.on_surface
            inputMethodHints: field.inputHints
            echoMode: field.echoMode
            font.pixelSize: 16
            clip: true
        }
    }
}
