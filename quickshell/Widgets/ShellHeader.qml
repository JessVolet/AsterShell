pragma ComponentBehavior: Bound
import QtQuick
import "../Motion/FrameGeometry.js" as Geometry

Item {
    id: header
    required property var theme
    property string activePanel: ""
    property real rightLimit: width
    readonly property var navigation: Geometry.navigationBounds(width,rightLimit)
    signal navigationRequested(string destination)

    Rectangle {
        x: 36; y: 24; width: 42; height: 42; radius: 13
        color: header.theme.colors.primary
        Glyph {
            name: "brand"; tint: header.theme.colors.on_primary
            anchors.centerIn: parent; width: 25; height: 25; opacity: 0.9
        }
    }
    Text {
        x: 90; y: 23; text: "ASTER"; color: header.theme.colors.on_surface
        font.pixelSize: 23; font.weight: Font.Bold; font.letterSpacing: 3
    }
    Text {
        x: 91; y: 49; text: "SHELL"; color: header.theme.colors.on_surface_variant
        font.pixelSize: 11; font.weight: Font.DemiBold; font.letterSpacing: 2
    }
    Row {
        x: header.navigation.x
        y: 17
        spacing: header.navigation.gap
        Repeater {
            model: [
                {id:"home", icon:"grid", label:"Inicio"},
                {id:"library", icon:"library", label:"Biblioteca"},
                {id:"recent", icon:"recent", label:"Recientes"},
                {id:"notes", icon:"notes", label:"Notas"},
                {id:"settings", icon:"settings", label:"Ajustes"}
            ]
            delegate: IconAction {
                required property var modelData
                width: header.navigation.button; height: 46
                theme: header.theme
                icon: modelData.icon
                label: modelData.label
                checked: modelData.id === (header.activePanel === "" ? "home" :
                    header.activePanel === "system" ? "settings" : header.activePanel)
                onTriggered: header.navigationRequested(modelData.id)
            }
        }
    }
}
