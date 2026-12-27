pragma ComponentBehavior: Bound
import QtQuick
import "../system/DockModel.js" as DockModel
import "IconPaths.js" as Icons

Item {
    id: dock
    required property var theme
    property var model: DockModel.defaults()
    property bool reduceMotion: false
    property int motionMs: 180
    readonly property var entries: DockModel.normalize(model)
    signal activated(var entry)
    signal exitRequested()

    readonly property real tileSize: 48
    readonly property real gap: 6
    property int hoverIndex: -1
    property int focusIndex: -1
    readonly property int hintIndex: hoverIndex >= 0 ? hoverIndex : focusIndex
    implicitWidth: entries.length ? 24 + entries.length * tileSize + (entries.length - 1) * gap : 0
    implicitHeight: entries.length ? 68 : 0

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: Qt.alpha(dock.theme.colors.surface_container, GraphicsInfo.api === GraphicsInfo.Software
            || dock.theme.appearance === "amoled" ? 1 : 0.94)
        border.color: Qt.alpha(dock.theme.colors.outline_variant, 0.85)
        border.width: 1
    }

    Flickable {
        id: viewport
        anchors.fill: parent
        anchors.leftMargin: 8
        anchors.rightMargin: 8
        contentWidth: tiles.width + 8
        contentHeight: height
        boundsBehavior: Flickable.StopAtBounds
        flickableDirection: Flickable.HorizontalFlick
        interactive: contentWidth > width
        clip: true

        function showTile(index) {
            const left = 4 + index * (dock.tileSize + dock.gap)
            const right = left + dock.tileSize
            if (left < contentX) contentX = Math.max(0, left - 4)
            else if (right > contentX + width)
                contentX = Math.min(Math.max(0, contentWidth - width), right - width + 4)
        }

        Row {
            id: tiles
            x: 4
            anchors.verticalCenter: parent.verticalCenter
            spacing: dock.gap
            Repeater {
                model: dock.entries
                delegate: Item {
                    id: tile
                    required property int index
                    required property var modelData
                    width: dock.tileSize
                    height: dock.tileSize
                    activeFocusOnTab: true
                    readonly property bool gamepadFocusable: enabled
                    function gamepadActivate() { if (enabled) dock.activated(modelData) }
                    Accessible.name: modelData.label
                    Accessible.role: Accessible.Button
                    onActiveFocusChanged: {
                        if (activeFocus) {
                            dock.focusIndex = index
                            viewport.showTile(index)
                        } else if (dock.focusIndex === index) {
                            dock.focusIndex = -1
                        }
                    }
                    Rectangle {
                        id: face
                        anchors.fill: parent
                        radius: 17
                        color: pointer.containsMouse || tile.activeFocus || pointer.pressed
                            ? dock.theme.colors.primary_container : "transparent"
                        scale: pointer.pressed ? 0.94 : 1
                        Behavior on scale {
                            enabled: !dock.reduceMotion
                            NumberAnimation { duration: Math.max(1, dock.motionMs); easing.type: Easing.OutCubic }
                        }
                        Glyph {
                            anchors.centerIn: parent
                            width: 25; height: 25
                            name: Icons.paths[tile.modelData.icon] ? tile.modelData.icon : "grid"
                            tint: pointer.containsMouse || tile.activeFocus || pointer.pressed
                                ? dock.theme.colors.on_primary_container : dock.theme.colors.on_surface
                        }
                    }
                    FocusCorners {
                        anchors.fill: parent
                        active: tile.activeFocus
                        color: dock.theme.colors.primary
                        reduceMotion: dock.reduceMotion
                        motionMs: dock.motionMs
                        inset: 2
                        armLength: 12
                        cornerRadius: 5
                        strokeWidth: 1.5
                        glowStrength: 0.35
                    }
                    MouseArea {
                        id: pointer
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onEntered: dock.hoverIndex = tile.index
                        onExited: if (dock.hoverIndex === tile.index) dock.hoverIndex = -1
                        onClicked: { tile.forceActiveFocus(); tile.gamepadActivate() }
                    }
                    Keys.onPressed: function(event) {
                        if (event.key === Qt.Key_Tab || event.key === Qt.Key_Escape) {
                            dock.exitRequested()
                            event.accepted = true
                        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
                            tile.gamepadActivate()
                            event.accepted = true
                        }
                    }
                }
            }
        }
    }

    Rectangle {
        id: hint
        visible: dock.hintIndex >= 0 && dock.hintIndex < dock.entries.length
        z: 2
        width: Math.min(Math.max(0, dock.width), hintText.implicitWidth + 24)
        height: 32
        radius: 12
        x: Math.max(0, Math.min(dock.width - width,
            12 + dock.hintIndex * (dock.tileSize + dock.gap) + dock.tileSize / 2 - viewport.contentX - width / 2))
        y: -height - 8
        color: dock.theme.colors.surface_container_high
        Text {
            id: hintText
            anchors.fill: parent
            anchors.leftMargin: 10
            anchors.rightMargin: 10
            text: dock.hintIndex >= 0 && dock.hintIndex < dock.entries.length ? dock.entries[dock.hintIndex].label : ""
            color: dock.theme.colors.on_surface
            font.pixelSize: 14
            verticalAlignment: Text.AlignVCenter
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight
        }
    }
}
