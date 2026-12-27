pragma ComponentBehavior: Bound
import QtQuick
import qs.DCommon.Widgets as Dux

Column {
    id: field
    required property var theme
    required property string label
    property string text: ""
    property int inputHints: Qt.ImhNone
    property int echoMode: TextInput.Normal
    readonly property bool gamepadFocusable: true
    function gamepadActivate() {
        if (!inputLoader.item) return
        if (field.echoMode === TextInput.Normal && field.inputHints === Qt.ImhNone)
            inputLoader.item.forceActiveFocus()
        else inputLoader.item.focusInput()
    }

    spacing: 3
    Text { text: field.label; color: field.theme.colors.on_surface_variant; font.pixelSize: 14 }
    Loader {
        id: inputLoader
        width: field.width
        height: 44
        // DTextField does not expose input-method hints. Keep the native input
        // for secrets and specialized keyboards so those hints remain intact.
        sourceComponent: field.echoMode === TextInput.Normal && field.inputHints === Qt.ImhNone
            ? standardInput : hintedInput
    }
    Component {
        id: standardInput
        Dux.DTextField {
            expressive: true
            text: field.text
            textColor: field.theme.colors.on_surface
            backgroundColor: field.theme.colors.surface_container_high
            onTextChanged: if (text !== field.text) field.text = text
        }
    }
    Component {
        id: hintedInput
        Rectangle {
            property alias text: nativeInput.text
            radius: 12
            color: field.theme.colors.surface_container_high
            border.width: nativeInput.activeFocus ? 2 : 0
            border.color: field.theme.colors.primary
            function focusInput() { nativeInput.forceActiveFocus() }
            TextInput {
                id: nativeInput
                anchors.fill: parent
                anchors.margins: 10
                text: field.text
                color: field.theme.colors.on_surface
                inputMethodHints: field.inputHints
                echoMode: field.echoMode
                font.pixelSize: 16
                clip: true
                onTextChanged: if (text !== field.text) field.text = text
            }
        }
    }
}
