pragma ComponentBehavior: Bound
import QtQuick
import Quickshell

// A short-lived status attached to the shell header. It never takes focus.
Item {
    id: pill
    required property var theme
    required property var software
    property bool reduceMotion: false
    property bool allowed: true
    signal openRequested()
    property bool showing: false
    readonly property var notice: software.activityNotice
    readonly property string stateLabel: !notice ? "" :
        notice.state === "running" ? "En curso" :
        notice.state === "cancelling" ? "Cancelando" :
        notice.state === "succeeded" ? "Completado" :
        notice.state === "failed" ? "Error" : "Estado desconocido"
    readonly property string actionLabel: !notice ? "" :
        ({install:"Instalación",update:"Actualización",uninstall:"Desinstalación",
          "atomic-upgrade":"Sistema Atomic","add-flathub":"Flathub"})[notice.kind] || "Software"
    width: Math.min(340, parent ? parent.width-24 : 340)
    height: 54
    opacity: showing && allowed ? 1 : 0
    visible: opacity > 0
    Behavior on opacity { NumberAnimation { duration: pill.reduceMotion ? 1 : 180; easing.type: Easing.OutCubic } }
    scale: pill.reduceMotion ? 1 : (showing ? 1 : 0.96)
    transformOrigin: Item.TopRight
    Behavior on scale { NumberAnimation { duration: pill.reduceMotion ? 1 : 180; easing.type: Easing.OutCubic } }
    onAllowedChanged: if (!allowed) showing=false
    Connections {
        target: pill.software
        function onNoticeSerialChanged() {
            pill.showing=true
            expiry.restart()
        }
    }
    Timer { id: expiry; interval: 5000; onTriggered: pill.showing=false }
    Rectangle {
        anchors.fill: parent
        radius: 22
        color: pill.theme.colors.surface_container_high
        border.width: 1
        border.color: pill.theme.colors.outline_variant
    }
    Item {
        x: 12; anchors.verticalCenter: parent.verticalCenter
        width: 30; height: 30
        Image {
            id: appIcon
            anchors.fill: parent
            source: pill.notice && pill.notice.appId
                ? pill.software.iconsById[pill.notice.appId] ||
                  (Quickshell.iconPath(pill.notice.appId,"application-x-executable") || "") : ""
            fillMode: Image.PreserveAspectFit
            visible: status === Image.Ready
        }
        Glyph {
            anchors.fill: parent
            visible: appIcon.status !== Image.Ready
            name: pill.notice && pill.notice.state === "succeeded" ? "check" : "download"
            tint: pill.theme.colors.primary
        }
        Rectangle {
            id: activityDot
            anchors.bottom: parent.bottom
            width: 8; height: 8; radius: 4
            color: pill.theme.colors.primary
            visible: pill.notice && pill.notice.state === "running"
            SequentialAnimation on opacity {
                running: pill.showing && pill.allowed && !pill.reduceMotion && activityDot.visible
                loops: Animation.Infinite
                NumberAnimation { to: 0.35; duration: 650 }
                NumberAnimation { to: 1; duration: 650 }
            }
        }
    }
    Column {
        x: 54; anchors.verticalCenter: parent.verticalCenter
        width: parent.width-66; spacing: 2
        Text {
            width: parent.width
            text: pill.actionLabel+" · "+pill.stateLabel
            color: pill.theme.colors.on_surface
            font.pixelSize: 15; font.weight: Font.DemiBold; elide: Text.ElideRight
        }
        Text {
            width: parent.width
            text: pill.notice ? pill.notice.appId || "Sistema" : ""
            color: pill.theme.colors.on_surface_variant
            font.pixelSize: 12; elide: Text.ElideRight
        }
    }
    MouseArea {
        anchors.fill: parent
        enabled: pill.showing && pill.allowed
        cursorShape: Qt.PointingHandCursor
        onClicked: { pill.showing=false; pill.openRequested() }
    }
}
