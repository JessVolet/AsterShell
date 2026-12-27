import QtQuick
import QtTest
import "../../quickshell/Widgets" as Widgets

Item {
    id: scene
    width: 400
    height: 240
    Rectangle {
        width: 100
        height: 100
        anchors.centerIn: parent
        color: "#222222"
        Widgets.GameCover {
            id: cover
            anchors.fill: parent
            radius: 0
            source: Qt.resolvedUrl("fixtures/proportions.png")
        }
    }
    TestCase {
        name: "GameCover"
        when: windowShown
        function test_crop_preserves_aspect_data() {
            return [
                { tag: "landscape", file: "fixtures/proportions.png" },
                { tag: "portrait", file: "fixtures/portrait.png" },
                { tag: "square", file: "fixtures/square.png" }
            ]
        }
        function test_crop_preserves_aspect(data) {
            cover.source = Qt.resolvedUrl(data.file)
            tryCompare(cover, "ready", true)
            waitForRendering(cover)
            wait(250)
            const image = grabImage(scene)
            compare(image.pixel(160, 120), Qt.rgba(0, 1, 0, 1))
            compare(image.pixel(200, 120), Qt.rgba(1, 1, 1, 1))
            compare(image.pixel(200, 95), Qt.rgba(0, 1, 0, 1))
            compare(image.pixel(175, 120), Qt.rgba(0, 1, 0, 1))
        }
    }
}
