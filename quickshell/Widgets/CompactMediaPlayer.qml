pragma ComponentBehavior: Bound
import QtQuick

Item {
    id: compact
    required property var ink
    required property var session
    property bool expandable: false
    signal expandRequested()

    AudioPulseBorder {
        anchors.fill: parent
        z: 3
        session: compact.session; ink: compact.ink; radius: 22
    }

    ArtworkBackdrop {
        anchors.fill: parent
        ink: compact.ink; radius: 22; tintOpacity: 0.78
        artUrl: compact.session.artUrl
        // Software rendering cannot mask the blurred image to the rounded surface.
        softwareSource: ""
    }
    AlbumArt {
        x: 10; anchors.verticalCenter: parent.verticalCenter
        width: Math.min(48,parent.height-16); height: width
        ink: compact.ink
        source: compact.session.artUrl; softwareSource: compact.session.softwareArt
    }
    Item {
        id: metadata
        x: 68; y: 0
        width: Math.max(0,transport.x-x-12); height: parent.height
        activeFocusOnTab: compact.expandable
        readonly property bool gamepadFocusable: compact.expandable
        function gamepadActivate() { if (compact.expandable) compact.expandRequested() }
        Accessible.name: "Ampliar reproductor"; Accessible.role: Accessible.Button
        Keys.onReturnPressed: if (compact.expandable) compact.expandRequested()
        Keys.onEnterPressed: if (compact.expandable) compact.expandRequested()
        Keys.onSpacePressed: if (compact.expandable) compact.expandRequested()
        Text {
            x: 0; anchors.verticalCenter: parent.verticalCenter; anchors.verticalCenterOffset: -9
            width: Math.max(0,parent.width-(compact.expandable ? 18 : 0))
            text: compact.session.title; color: compact.ink.text
            font.pixelSize: 16; font.weight: Font.DemiBold
            elide: Text.ElideRight; textFormat: Text.PlainText
        }
        Text {
            x: 0; anchors.verticalCenter: parent.verticalCenter; anchors.verticalCenterOffset: 11
            width: parent.width
            text: compact.session.artist; color: compact.ink.secondary
            font.pixelSize: 12; elide: Text.ElideRight; textFormat: Text.PlainText
        }
        Glyph {
            visible: compact.expandable
            anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
            width: 18; height: 18; name: "expand"; tint: compact.ink.secondary
        }
        MouseArea {
            anchors.fill: parent; enabled: compact.expandable
            cursorShape: Qt.PointingHandCursor
            Accessible.name: "Ampliar reproductor"; Accessible.role: Accessible.Button
            onClicked: compact.expandRequested()
        }
    }
    TransportControls {
        id: transport
        anchors.right: parent.right; anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        ink: compact.ink; session: compact.session; compact: true
    }
    Rectangle {
        x: 68; y: parent.height-7
        width: Math.max(0,transport.x-80); height: 2; radius: 1
        color: compact.ink.outline
        Rectangle {
            width: parent.width * (compact.session.duration > 0
                ? Math.max(0,Math.min(1,compact.session.position/compact.session.duration)) : 0)
            height: parent.height; radius: 1; color: compact.ink.accent
        }
    }
}
