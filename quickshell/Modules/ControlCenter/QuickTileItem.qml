pragma ComponentBehavior: Bound
import QtQuick
import "../../Widgets"

Rectangle {
    id: tile
    required property var theme
    required property var tileData
    property bool editMode: false
    property bool grabbed: false
    property bool dropTarget: false
    property string ccKey: "tile-"+tileData.id
    signal toggled()
    signal expandRequested()
    signal focused(string key)
    signal dragMoved(real x, real y)
    signal dragFinished()
    function ccActivate() { toggled() }
    radius: grabbed ? Math.min(height/2,36) : Math.min(height/2,32)
    border.width: dropTarget ? 2 : 0
    border.color: theme.colors.primary
    Accessible.role: Accessible.Button
    Accessible.name: tileData.title+" · "+tileData.subtitle
    color: tileData.active ? theme.colors.primary_container : theme.colors.surface_container_high
    scale: grabbed ? 1.025 : pointer.pressed ? 0.97 : 1
    Behavior on scale { enabled: !tile.theme.reduceMotion; NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
    Behavior on radius { enabled: !tile.theme.reduceMotion; NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
    Behavior on color { ColorAnimation { duration: tile.theme.reduceMotion ? 0 : 140 } }
    Rectangle {
        id: badge
        x: 12; anchors.verticalCenter: parent.verticalCenter
        width: Math.min(48,parent.height-16); height: width; radius: width/2
        color: tile.tileData.active ? tile.theme.colors.primary : tile.theme.colors.surface_container_highest
        Glyph {
            anchors.centerIn: parent; width: 25; height: 25
            name: tile.tileData.icon
            tint: tile.tileData.active ? tile.theme.colors.on_primary : tile.theme.colors.on_surface
        }
    }
    Column {
        x: badge.x+badge.width+10; anchors.verticalCenter: parent.verticalCenter
        width: Math.max(0,parent.width-x-(tile.editMode ? 28 : split.width+8)); spacing: 3
        Text {
            width: parent.width; text: tile.tileData.title; elide: Text.ElideRight
            color: tile.tileData.active ? tile.theme.colors.on_primary_container : tile.theme.colors.on_surface
            font.pixelSize: 20; font.weight: Font.DemiBold
        }
        Text {
            width: parent.width; text: tile.tileData.subtitle; elide: Text.ElideRight
            color: tile.tileData.active ? tile.theme.colors.on_primary_container : tile.theme.colors.on_surface_variant
            font.pixelSize: 15
        }
    }
    MouseArea {
        id: pointer
        anchors.left: parent.left; anchors.top: parent.top; anchors.bottom: parent.bottom
        width: tile.editMode ? tile.width : tile.width-split.width
        preventStealing: true
        onPressed: tile.focused(tile.ccKey)
        onClicked: if (!tile.editMode) tile.toggled()
        onPressAndHold: if (!tile.editMode) tile.expandRequested()
        onPositionChanged: function(mouse) {
            if (pressed && tile.editMode) {
                const p = tile.mapToItem(null,mouse.x,mouse.y)
                tile.dragMoved(p.x,p.y)
            }
        }
        onReleased: if (tile.editMode) tile.dragFinished()
        onCanceled: if (tile.editMode) tile.dragFinished()
    }
    Item {
        id: split
        visible: !tile.editMode
        anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
        width: Math.min(76,Math.max(46,tile.width*0.23)); height: parent.height
        property string ccKey: "details-"+tile.tileData.id
        function ccActivate() { tile.expandRequested() }
        Accessible.role: Accessible.Button
        Accessible.name: "Detalles de "+tile.tileData.title
        Rectangle {
            anchors.fill: parent; anchors.margins: 6
            radius: Math.min(26,height/2)
            color: splitPointer.pressed ? Qt.alpha(tile.theme.colors.primary,0.22) :
                Qt.alpha(tile.tileData.active ? tile.theme.colors.on_primary_container : tile.theme.colors.on_surface,0.06)
        }
        Rectangle {
            x: 0; anchors.verticalCenter: parent.verticalCenter
            width: 1; height: Math.max(0,parent.height*0.55)
            color: Qt.alpha(tile.tileData.active ? tile.theme.colors.on_primary_container : tile.theme.colors.on_surface_variant,0.32)
        }
        Text {
            anchors.centerIn: parent; text: "›"; font.pixelSize: 32
            color: tile.tileData.active ? tile.theme.colors.on_primary_container : tile.theme.colors.on_surface_variant
        }
        MouseArea {
            id: splitPointer
            anchors.fill: parent
            onClicked: { tile.focused(split.ccKey); split.ccActivate() }
        }
    }
    Text {
        visible: tile.editMode
        anchors.right: parent.right; anchors.rightMargin: 12; anchors.verticalCenter: parent.verticalCenter
        text: "≡"; font.pixelSize: 26; color: tile.theme.colors.on_surface_variant
    }
}
