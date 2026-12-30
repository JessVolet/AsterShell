pragma ComponentBehavior: Bound
import QtQuick
import "../../Widgets"

Item {
    id: detail
    required property var theme
    required property string detailId
    required property string title
    required property var itemsModel
    property var controller
    property string message: ""
    property string networkSection: "wifi"
    signal itemSelected(string id)
    signal backRequested()
    signal focused(string key)
    signal networkSectionRequested(string section)
    Rectangle {
        anchors.fill: parent; radius: 26; color: detail.theme.colors.surface_container
    }
    Text {
        x: 18; y: 14; text: detail.title
        color: detail.theme.colors.on_surface; font.pixelSize: 23; font.weight: Font.DemiBold
    }
    Rectangle {
        id: back
        property string ccKey: "detail-back"
        function ccActivate() { detail.backRequested() }
        anchors.right: parent.right; anchors.rightMargin: 14; y: 10
        width: 40; height: 40; radius: 20; color: detail.theme.colors.surface_container_high
        Glyph { anchors.centerIn: parent; width: 22; height: 22; name: "back"; tint: detail.theme.colors.on_surface }
        MouseArea { anchors.fill: parent; onClicked: detail.backRequested() }
    }
    Text {
        visible: detail.detailId === "bt" && !!detail.controller.scanning
        anchors.right: back.left; anchors.rightMargin: 10; y: 20
        text: "Escaneando…"; color: detail.theme.colors.primary; font.pixelSize: 15
        SequentialAnimation on opacity {
            running: detail.visible && !!detail.controller.scanning && !detail.theme.reduceMotion
            loops: Animation.Infinite
            NumberAnimation { to: 0.55; duration: 700 }
            NumberAnimation { to: 1; duration: 700 }
        }
    }
    Rectangle {
        visible: detail.detailId === "tdp"
        x: 16; y: 60; width: parent.width-32; height: 80; radius: 18
        color: detail.theme.colors.surface_container_high
        Rectangle {
            width: parent.width*Math.max(0,detail.controller.batteryPercent)/100
            height: parent.height; radius: 18
            color: detail.theme.colors.primary_container
            Behavior on width { enabled: !detail.theme.reduceMotion; NumberAnimation { duration: 220 } }
        }
        Text {
            x: 14; anchors.verticalCenter: parent.verticalCenter
            text: detail.controller.batteryPercent < 0 ? "Sin batería" : detail.controller.batteryPercent+"% · "+detail.controller.services.batteryState+
                (detail.controller.batteryEstimate ? " · "+detail.controller.batteryEstimate : "")
            color: detail.theme.colors.on_surface; font.pixelSize: 19; font.weight: Font.DemiBold
        }
    }
    Row {
        visible: detail.detailId === "wifi"
        x: 16; y: 56; spacing: 8
        Repeater {
            model: [{id:"ethernet",label:"Ethernet"},{id:"wifi",label:"Wi-Fi"}]
            delegate: Rectangle {
                id: segment
                required property var modelData
                property string ccKey: "section-"+modelData.id
                function ccActivate() { detail.networkSectionRequested(modelData.id) }
                width: 110; height: 36; radius: detail.networkSection === modelData.id ? 18 : 12
                color: detail.networkSection === modelData.id ? detail.theme.colors.primary_container : detail.theme.colors.surface_container_high
                Text {
                    anchors.centerIn: parent; text: segment.modelData.label; font.pixelSize: 15
                    color: detail.networkSection === segment.modelData.id ? detail.theme.colors.on_primary_container : detail.theme.colors.on_surface
                }
                MouseArea { anchors.fill: parent; onClicked: { detail.focused(segment.ccKey); segment.ccActivate() } }
            }
        }
    }
    Row {
        visible: detail.detailId === "tdp"
        x: 16; y: 150; spacing: 8
        Repeater {
            model: detail.detailId === "tdp" ? detail.itemsModel : []
            delegate: Rectangle {
                id: profile
                required property var modelData
                property string ccKey: "item-"+modelData.id
                function ccActivate() { detail.itemSelected(modelData.id) }
                enabled: modelData.available !== false
                opacity: enabled ? 1 : 0.5
                width: (detail.width-48)/3; height: 42
                radius: modelData.active ? 21 : 14
                color: modelData.active ? detail.theme.colors.primary_container : detail.theme.colors.surface_container_high
                Behavior on radius { NumberAnimation { duration: detail.theme.reduceMotion ? 0 : 160 } }
                Text {
                    anchors.centerIn: parent; text: profile.modelData.label; font.pixelSize: 15
                    color: profile.modelData.active ? detail.theme.colors.on_primary_container : detail.theme.colors.on_surface
                }
                MouseArea { anchors.fill: parent; onClicked: { detail.focused(profile.ccKey); profile.ccActivate() } }
            }
        }
    }
    Flickable {
        id: list
        x: 16; y: detail.detailId === "wifi" ? 100 : detail.detailId === "tdp" ? 202 : 60
        width: parent.width-32; height: parent.height-y-14
        contentWidth: width; contentHeight: content.implicitHeight
        clip: true; boundsBehavior: Flickable.StopAtBounds
        function reveal(item) {
            const p=item.mapToItem(content,0,0)
            if (p.y < contentY) contentY=Math.max(0,p.y)
            else if (p.y+item.height > contentY+height)
                contentY=Math.min(contentHeight-height,p.y+item.height-height)
        }
        Column {
            id: content
            width: list.width; spacing: 8
            Repeater {
                model: detail.detailId === "tdp" ? [] : detail.itemsModel
                delegate: Item {
                    id: entry
                    required property var modelData
                    width: content.width
                    height: 48+(modelData.group ? 28 : 0)
                    Text {
                        visible: !!entry.modelData.group
                        text: entry.modelData.group || ""
                        color: detail.theme.colors.on_surface_variant; font.pixelSize: 15
                    }
                Rectangle {
                    id: row
                    property var modelData: entry.modelData
                    property string ccKey: "item-"+modelData.id
                    function ccActivate() { detail.itemSelected(modelData.id) }
                    enabled: modelData.available !== false
                    opacity: enabled ? 1 : 0.5
                    y: entry.modelData.group ? 28 : 0
                    width: content.width; height: 48; radius: modelData.active ? 24 : 15
                    color: modelData.active ? detail.theme.colors.primary_container : detail.theme.colors.surface_container_high
                    Text {
                        x: 12; width: parent.width-(row.modelData.kind === "switch" ? 82 : 38); anchors.verticalCenter: parent.verticalCenter
                        text: row.modelData.label; elide: Text.ElideRight
                        color: row.modelData.active ? detail.theme.colors.on_primary_container : detail.theme.colors.on_surface
                        font.pixelSize: 17
                    }
                    Text {
                        anchors.right: parent.right; anchors.rightMargin: 12; anchors.verticalCenter: parent.verticalCenter
                        visible: row.modelData.kind !== "switch"
                        text: row.modelData.active ? "✓" : "›"
                        color: row.modelData.active ? detail.theme.colors.on_primary_container : detail.theme.colors.on_surface_variant
                        font.pixelSize: 22
                    }
                    Rectangle {
                        visible: row.modelData.kind === "switch"
                        anchors.right: parent.right; anchors.rightMargin: 12; anchors.verticalCenter: parent.verticalCenter
                        width: 56; height: 28; radius: 14
                        color: row.modelData.active ? detail.theme.colors.primary : detail.theme.colors.surface_container_highest
                        Rectangle {
                            x: row.modelData.active ? 30 : 4
                            anchors.verticalCenter: parent.verticalCenter
                            width: 22; height: 22; radius: 11
                            color: row.modelData.active ? detail.theme.colors.on_primary : detail.theme.colors.on_surface_variant
                            Behavior on x { enabled: !detail.theme.reduceMotion; NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
                        }
                    }
                    MouseArea { anchors.fill: parent; onClicked: { detail.focused(row.ccKey); row.ccActivate() } }
                }
                }
            }
            Text {
                visible: detail.detailId === "tdp"
                width: parent.width
                text: "Salud de batería · "+(detail.controller.batteryHealth < 0 ? "No disponible" : detail.controller.batteryHealth+"%")
                color: detail.theme.colors.on_surface_variant; font.pixelSize: 16
            }
            Text {
                visible: detail.itemsModel.length === 0
                width: parent.width; wrapMode: Text.WordWrap
                text: detail.detailId === "apps" ? "No hay ventanas disponibles." : "No hay dispositivos disponibles."
                color: detail.theme.colors.on_surface_variant; font.pixelSize: 17
            }
        }
    }
    function reveal(item) { if (item && item !== back) list.reveal(item) }
}
