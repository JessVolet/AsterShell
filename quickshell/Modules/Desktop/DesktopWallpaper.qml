pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Wayland
import "../../Widgets"

// The compositor's background layer remains behind native application windows.
PanelWindow {
    id: desktop
    required property var output
    required property var preferences
    required property color fallbackColor
    screen: output
    visible: true
    color: fallbackColor
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    mask: Region {}
    WlrLayershell.namespace: "aster-desktop-wallpaper"
    WlrLayershell.layer: WlrLayer.Background
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    WallpaperLayer {
        anchors.fill: parent
        baseColor: desktop.fallbackColor
        baseUrl: desktop.preferences.backgroundUrl
        reduceMotion: desktop.preferences.reduceMotion
    }
}
