pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Window

Item {
    id: preview
    required property var theme
    property url imageUrl
    property string title: "Vista previa"
    implicitHeight: 144
    Rectangle {
        anchors.fill: parent; radius: 22
        color: preview.theme.colors.surface_container_high
    }
    Image {
        anchors.fill: parent
        source: preview.imageUrl
        visible: status === Image.Ready
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        sourceSize.width: Math.max(1,Math.ceil(width*Screen.devicePixelRatio))
        sourceSize.height: Math.max(1,Math.ceil(height*Screen.devicePixelRatio))
    }
    Rectangle {
        anchors.left: parent.left; anchors.bottom: parent.bottom; anchors.margins: 12
        width: titleText.implicitWidth+24; height: 36; radius: 18
        color: preview.theme.colors.primary_container
        Text {
            id: titleText
            anchors.centerIn: parent; text: preview.title
            color: preview.theme.colors.on_primary_container
            font.pixelSize: 16; font.weight: Font.DemiBold
        }
    }
}
