pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: curtain
    required property var output
    required property var transition
    required property var theme
    screen: output
    visible: transition.active
    color: "transparent"
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    mask: Region {}
    WlrLayershell.namespace: "aster-power-transition"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    Item {
        anchors.fill: parent
        opacity: curtain.transition.progress
        Rectangle {
            anchors.fill: parent
            color: curtain.theme.canvasColor
        }
        Column {
            anchors.centerIn: parent
            spacing: 12
            scale: 0.92 + 0.08 * curtain.transition.progress
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "ASTER"
                color: curtain.theme.colors.primary
                font.pixelSize: 36
                font.weight: Font.Bold
                font.letterSpacing: 5
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: ({startup:"Iniciando",suspend:"Suspendiendo",reboot:"Reiniciando",poweroff:"Apagando"})[curtain.transition.phase] || ""
                color: curtain.theme.colors.on_surface_variant
                font.pixelSize: 18
            }
        }
    }
}
