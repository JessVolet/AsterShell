pragma ComponentBehavior: Bound
import QtQuick
import "../Services/System/IslandActivities.js" as Activities

// Shared by the resting island and the expanded control center.
Item {
    id: header
    required property var theme
    required property string timeText
    required property string dateText
    required property bool hasBattery
    required property real batteryLevel
    required property string batteryState
    property var activities: Activities.normalize([])
    readonly property var visibleActivities: activities.filter(function(a) { return a.visible })
    property int notificationCount: 0
    property bool expanded: false
    property bool standalone: false
    readonly property bool compact: width < 340
    readonly property real segmentWidth: Math.max(0,width-62)
    signal requested(string page)

    Rectangle {
        anchors.fill: parent
        visible: header.standalone
        radius: height/2
        color: header.theme.colors.surface_container
    }

    component Segment: Rectangle {
        id: segment
        required property string page
        required property string caption
        required property string detail
        required property string symbol
        property bool battery: false
        property bool alert: false
        radius: 19
        readonly property bool gamepadFocusable: true
        function gamepadActivate() { header.requested(page) }
        border.width: activeFocus ? 2 : 0
        border.color: header.theme.colors.primary
        color: pointer.containsMouse || (header.expanded && pointer.pressed)
            ? Qt.alpha(header.theme.colors.primary,0.18) : Qt.alpha(header.theme.colors.primary,0.07)
        Behavior on color { ColorAnimation { duration: 120 } }
        Item {
            id: mark
            x: header.compact ? 5 : 10; anchors.verticalCenter: parent.verticalCenter
            width: segment.battery ? (header.compact ? 22 : 29) : (header.compact ? 19 : 25); height: 28
            Glyph {
                visible: !segment.battery
                anchors.centerIn: parent
                name: segment.symbol
                tint: segment.alert ? header.theme.colors.primary : header.theme.colors.on_surface_variant
                width: header.compact ? 18 : 24; height: width
            }
            Item {
                visible: segment.battery
                anchors.centerIn: parent
                width: header.compact ? 22 : 28; height: 16
                Rectangle {
                    x: 0; y: 1; width: parent.width-4; height: 14; radius: 4
                    color: "transparent"
                    border.width: 1.5; border.color: header.theme.colors.on_surface_variant
                    Rectangle {
                        x: 3; y: 3; height: 8; radius: 2
                        width: header.hasBattery ? Math.max(0,parent.width-6)*Math.max(0,Math.min(1,header.batteryLevel)) : 0
                        color: header.theme.colors.primary
                    }
                }
                Rectangle {
                    x: parent.width-3; y: 5; width: 3; height: 6; radius: 1.5
                    color: header.theme.colors.on_surface_variant
                }
            }
        }
        Column {
            x: mark.x+mark.width+(header.compact ? 4 : 7)
            anchors.verticalCenter: parent.verticalCenter
            width: Math.max(0,segment.width-x-(header.compact ? 3 : 8))
            spacing: 1
            Text {
                width: parent.width
                text: segment.caption
                color: header.theme.colors.on_surface
                font.pixelSize: header.compact ? 14 : 17; font.weight: Font.DemiBold
                elide: Text.ElideRight
            }
            Text {
                width: parent.width
                text: segment.detail
                color: header.theme.colors.on_surface_variant
                font.pixelSize: header.compact ? 10 : 12
                elide: Text.ElideRight
            }
        }
        MouseArea {
            id: pointer
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            property real startY: 0
            property bool swiped: false
            onPressed: function(mouse) { startY=mouse.y; swiped=false }
            onPositionChanged: function(mouse) {
                if (pressed && mouse.y-startY>24 && !swiped) {
                    swiped=true
                    header.requested("overview")
                }
            }
            onClicked: if (!swiped) header.requested(segment.page)
            onPressAndHold: { swiped=true; header.requested("overview") }
        }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: header.requested("overview")
    }
    Row {
        anchors.fill: parent
        anchors.topMargin: 4; anchors.bottomMargin: 4
        spacing: 6
        Repeater {
            model: header.visibleActivities
            delegate: Segment {
                required property var modelData
                width: Math.max(0, (header.width - 50 - 6 * header.visibleActivities.length) / Math.max(1, header.visibleActivities.length))
                height: parent.height
                page: modelData.id
                battery: modelData.id === "battery"
                symbol: modelData.id === "calendar" ? "clock" : "notifications"
                caption: modelData.id === "battery" ? (header.hasBattery ? Math.round(header.batteryLevel*100)+"%" : "—")
                    : modelData.id === "calendar" ? header.timeText : String(header.notificationCount)
                detail: modelData.id === "battery" ? (header.hasBattery ? header.batteryState : "Sin batería")
                    : modelData.id === "calendar" ? header.dateText : "Avisos"
                alert: modelData.id === "notifications" && header.notificationCount > 0
            }
        }
        Rectangle {
            id: controlButton
            width: 44; height: width; radius: width/2
            anchors.verticalCenter: parent.verticalCenter
            readonly property bool gamepadFocusable: true
            function gamepadActivate() { header.requested("overview") }
            color: controlPointer.containsMouse || controlPointer.pressed
                ? header.theme.colors.primary : header.theme.colors.primary_container
            border.width: activeFocus ? 2 : 0
            border.color: header.theme.colors.primary
            Behavior on color { ColorAnimation { duration: 120 } }
            Glyph {
                anchors.centerIn: parent
                name: "tune"
                tint: controlPointer.containsMouse || controlPointer.pressed
                    ? header.theme.colors.on_primary : header.theme.colors.on_primary_container
                width: 24; height: 24
            }
            MouseArea {
                id: controlPointer
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: header.requested("overview")
            }
        }
    }
}
