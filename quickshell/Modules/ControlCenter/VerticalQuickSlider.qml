pragma ComponentBehavior: Bound
import QtQuick
import "../../Widgets"

Item {
    id: slider
    required property var theme
    required property string focusKey
    required property string label
    required property string icon
    property real value: 0
    property bool available: true
    property bool muted: false
    property real stepSize: 0.05
    signal valueEdited(real value)
    signal iconClicked()
    signal focused(string key)
    readonly property real shown: Math.max(0,Math.min(1,value))
    function ccAdjust(delta, repeat) {
        if (available) valueEdited(Math.max(0,Math.min(1,Math.round((shown+delta*(repeat ? 0.10 : stepSize))*100)/100)))
    }
    function ccActivate() { if (available) iconClicked() }
    property string ccKey: focusKey
    Accessible.role: Accessible.Slider
    Accessible.name: label
    opacity: available ? 1 : 0.55
    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        text: slider.available ? Math.round(slider.shown*100)+"%" : "—"
        color: slider.theme.colors.on_surface
        font.pixelSize: 18; font.weight: Font.DemiBold
    }
    Rectangle {
        id: track
        x: (parent.width-width)/2; y: 32
        width: Math.min(54,parent.width-8); height: Math.max(24,parent.height-98)
        radius: width/2; color: slider.theme.colors.surface_container_highest
        Rectangle {
            anchors.bottom: parent.bottom
            width: parent.width; height: parent.height*slider.shown
            radius: Math.min(width/2,height/2); color: slider.theme.colors.primary
            Behavior on height { enabled: !slider.theme.reduceMotion; NumberAnimation { duration: 100 } }
        }
    }
    MouseArea {
        x: 0; y: track.y; width: parent.width; height: track.height
        enabled: slider.available
        preventStealing: true
        function edit(y) { slider.valueEdited(Math.round(Math.max(0,Math.min(1,1-y/height))*100)/100) }
        onPressed: function(mouse) { slider.focused(slider.focusKey); edit(mouse.y) }
        onPositionChanged: function(mouse) { if (pressed) edit(mouse.y) }
    }
    Rectangle {
        id: button
        property string ccKey: slider.focusKey+"-icon"
        function ccActivate() { slider.ccActivate() }
        anchors.bottom: parent.bottom; anchors.horizontalCenter: parent.horizontalCenter
        width: 52; height: 52; radius: 20
        color: slider.muted ? slider.theme.colors.primary_container : slider.theme.colors.surface_container_high
        Glyph {
            anchors.centerIn: parent; width: 26; height: 26
            name: slider.icon
            tint: slider.muted ? slider.theme.colors.on_primary_container : slider.theme.colors.on_surface
        }
        MouseArea {
            anchors.fill: parent; enabled: slider.available
            onClicked: { slider.focused(button.ccKey); slider.ccActivate() }
        }
    }
}
