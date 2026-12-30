pragma ComponentBehavior: Bound
import QtQuick
import "../../Widgets"

Item {
    id: header
    required property var theme
    required property var controller
    property string tab: "overview"
    readonly property bool stacked: width < 650
    signal tabRequested(string id)
    signal actionRequested(string id)
    signal focused(string key)
    Row {
        id: tabs
        y: header.stacked ? 0 : (header.height-height)/2
        spacing: header.width < 850 ? 2 : 5
        Repeater {
            model: [{id:"overview",label:"Rápido"},{id:"tdp",label:"Energía"},
                {id:"wifi",label:"Red"},{id:"bt",label:"Bluetooth"},{id:"audio",label:"Audio"}]
            delegate: Rectangle {
                id: tabButton
                required property var modelData
                property string ccKey: "tab-"+modelData.id
                Accessible.role: Accessible.Button
                Accessible.name: modelData.label
                function ccActivate() { header.tabRequested(modelData.id) }
                width: title.implicitWidth+(header.width < 850 ? 14 : 26); height: 46; radius: header.tab === modelData.id ? 23 : 15
                color: header.tab === modelData.id ? header.theme.colors.primary_container : "transparent"
                Text {
                    id: title
                    anchors.centerIn: parent; text: tabButton.modelData.label
                    font.pixelSize: header.width < 850 ? 14 : 17; font.weight: Font.DemiBold
                    color: header.tab === tabButton.modelData.id ? header.theme.colors.on_primary_container : header.theme.colors.on_surface_variant
                }
                MouseArea { anchors.fill: parent; onClicked: { header.focused(tabButton.ccKey); tabButton.ccActivate() } }
            }
        }
    }
    Rectangle {
        id: status
        property string ccKey: "action-battery"
        function ccActivate() { header.actionRequested("battery") }
        Accessible.role: Accessible.Button
        Accessible.name: "Batería y perfil de energía"
        x: header.stacked ? 0 : actions.x-width-8
        y: header.stacked ? 48 : (header.height-height)/2
        width: 170; height: 48; radius: 24
        color: header.theme.colors.surface_container_high
        Glyph {
            x: 10; anchors.verticalCenter: parent.verticalCenter
            width: 22; height: 22; name: "battery"; tint: header.theme.colors.primary
        }
        Text {
            id: statusText
            x: 38; anchors.verticalCenter: parent.verticalCenter
            width: Math.max(0,parent.width-x-8); elide: Text.ElideRight
            text: (header.controller.batteryPercent < 0 ? "—" : header.controller.batteryPercent+"%")+" · "+header.controller.profileLabel
            font.pixelSize: 15; color: header.theme.colors.on_surface
        }
        MouseArea { anchors.fill: parent; onClicked: { header.focused(status.ccKey); status.ccActivate() } }
    }
    Row {
        id: actions
        anchors.right: parent.right; y: header.stacked ? 48 : (header.height-height)/2
        spacing: header.width < 850 ? 4 : 8
        Repeater {
            model: [{id:"edit",icon:"navigation.edit"},{id:"settings",icon:"system.settings"},{id:"power",icon:"power.power"},{id:"dismiss",icon:"navigation.down"}]
            delegate: Rectangle {
                id: action
                required property var modelData
                property string ccKey: "action-"+modelData.id
                Accessible.role: Accessible.Button
                Accessible.name: ({"edit":"Editar","settings":"Configuración","power":"Energía del sistema","dismiss":"Cerrar centro de control"})[modelData.id] || ""
                function ccActivate() { header.actionRequested(modelData.id) }
                width: header.width < 850 ? 38 : 48; height: width; radius: width/2
                color: header.theme.colors.secondary_container
                Glyph { anchors.centerIn: parent; width: 24; height: 24; name: action.modelData.id === "dismiss" ? "back" : action.modelData.icon; rotation: action.modelData.id === "dismiss" ? -90 : 0; tint: header.theme.colors.on_secondary_container }
                MouseArea { anchors.fill: parent; onClicked: { header.focused(action.ccKey); action.ccActivate() } }
            }
        }
    }
}
