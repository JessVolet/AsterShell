pragma ComponentBehavior: Bound
import QtQuick

Item {
    id: list
    required property var ink
    required property var entries
    required property var wallpaperInk
    signal dismissed(int index)
    readonly property real rowHeight: 64
    implicitHeight: 38 + Math.min(2,entries.length)*rowHeight
    Text {
        x: 4; y: 0
        text: "Notificaciones"; color: list.wallpaperInk.text
        style: Text.Outline; styleColor: Qt.alpha(list.wallpaperInk.scrim,0.65)
        font.pixelSize: 17; font.weight: Font.DemiBold
    }
    Text {
        anchors.right: parent.right; anchors.rightMargin: 4; y: 2
        text: list.entries.length ? list.entries.length + " avisos" : ""
        color: list.wallpaperInk.text; font.pixelSize: 13
        style: Text.Outline; styleColor: Qt.alpha(list.wallpaperInk.scrim,0.65)
    }
    Text {
        visible: list.entries.length === 0
        x: 4; y: 38; text: "Sin notificaciones"
        color: list.wallpaperInk.text; font.pixelSize: 14
        style: Text.Outline; styleColor: Qt.alpha(list.wallpaperInk.scrim,0.65)
    }
    Flickable {
        x: 0; y: 38; width: parent.width; height: Math.min(2,list.entries.length)*list.rowHeight
        contentWidth: width; contentHeight: list.entries.length*list.rowHeight
        clip: true; boundsBehavior: Flickable.StopAtBounds
        Repeater {
            model: list.entries.length
            delegate: Item {
                id: entry
                required property int index
                readonly property var notification: list.entries[index] || ({})
                y: index*list.rowHeight; width: parent.width; height: list.rowHeight
                Rectangle {
                    anchors.fill: parent; anchors.bottomMargin: 8
                    radius: 17; color: list.ink.glass
                }
                Rectangle {
                    x: 12; y: 10; width: 36; height: 36; radius: 12; color: list.ink.soft
                    Rectangle {
                        anchors.centerIn: parent
                        width: 8; height: 8; radius: 4; color: list.ink.accent
                    }
                }
                Text {
                    x: 60; y: 8; width: parent.width-90
                    text: entry.notification.summary || "Notificación"; color: list.ink.text
                    font.pixelSize: 15; font.weight: Font.DemiBold; elide: Text.ElideRight
                    textFormat: Text.PlainText
                }
                Text {
                    x: 60; y: 30; width: parent.width-90
                    text: entry.notification.body || entry.notification.appName || ""
                    color: list.ink.secondary; font.pixelSize: 12; elide: Text.ElideRight
                    textFormat: Text.PlainText
                }
                Item {
                    anchors.right: parent.right; width: 42; height: parent.height
                    Glyph {
                        anchors.centerIn: parent; width: 18; height: 18
                        name: "close"; tint: list.ink.secondary
                    }
                    MouseArea {
                        anchors.fill: parent
                        Accessible.name: "Descartar notificación"; Accessible.role: Accessible.Button
                        onClicked: list.dismissed(entry.index)
                    }
                }
            }
        }
    }
}
