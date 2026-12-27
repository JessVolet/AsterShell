import QtQuick
import "../Modules/Home/Elements"

// Register in Services/CustomElements.js to use this example.
ElementContent {
    id: card
    Rectangle {
        anchors.fill: parent
        color: Qt.alpha(card.accent,0.18)
        radius: 16
    }
    Text {
        anchors.centerIn: parent
        text: card.services.timeText
        color: card.theme.colors.on_surface
        font.pixelSize: Math.max(12,Math.min(card.width/4,card.height/2))
        font.weight: Font.Bold
    }
}
