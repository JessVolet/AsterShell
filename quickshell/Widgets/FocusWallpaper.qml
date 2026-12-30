pragma ComponentBehavior: Bound
import QtQuick

// Images are loaded into a hidden buffer before they replace the visible art.
Item {
    id: root
    property url baseUrl
    property url focusUrl
    property bool containFocus: false
    property bool focused: false
    property bool reduceMotion: false
    property int duration: 280

    readonly property bool baseReady: baseLayer.hasImage && baseUrl.toString() !== ""
        && baseLayer.failedUrl !== baseUrl.toString()
    readonly property var baseImage: baseLayer.currentImage
    readonly property bool focusReady: focusLayer.hasImage
    readonly property real focusAmount: focusLayer.opacity
    readonly property url baseDisplayUrl: baseLayer.currentUrl
    readonly property url focusDisplayUrl: focusLayer.currentUrl
    clip: true

    component ArtBuffer: Item {
        id: buffer
        property url requestedUrl
        property bool contain: false
        property bool reduceMotion: false
        property int duration: 280
        property int activeSlot: -1
        property int pendingSlot: -1
        property real blend: 0
        readonly property bool hasImage: activeSlot >= 0
        readonly property var currentImage: activeSlot === 0 ? first : activeSlot === 1 ? second : null
        property string currentUrl: ""
        property string failedUrl: ""

        function commit() {
            if (pendingSlot < 0) return
            const incoming = pendingSlot
            activeSlot = incoming
            currentUrl = slot(incoming).source.toString()
            pendingSlot = -1
            blend = 0
        }

        function slot(index) {
            return index === 0 ? first : second
        }

        function prepare() {
            const url = requestedUrl.toString()
            failedUrl = ""
            if (fade.running) {
                fade.stop()
                commit()
            }
            pendingSlot = -1
            if (!url.length || url === currentUrl) return
            const next = activeSlot === 0 ? 1 : 0
            pendingSlot = next
            const image = slot(next)
            if (image.source.toString() === url && image.status === Image.Ready) {
                loaded(next)
            } else {
                // Reset an identical failed source so a later request can retry.
                if (image.source.toString() === url) image.source = ""
                image.source = requestedUrl
            }
        }

        function loaded(index) {
            if (index !== pendingSlot) return
            const image = slot(index)
            if (image.source.toString() !== requestedUrl.toString()) return
            if (image.status === Image.Error) {
                failedUrl = requestedUrl.toString()
                pendingSlot = -1
                return
            }
            if (image.status !== Image.Ready) return
            if (!hasImage || reduceMotion || duration <= 0) commit()
            else {
                blend = 0
                fade.start()
            }
        }

        onRequestedUrlChanged: prepare()
        onReduceMotionChanged: {
            if (reduceMotion && fade.running) {
                fade.stop()
                commit()
            }
        }
        Component.onCompleted: prepare()

        Image {
            id: first
            anchors.fill: parent
            fillMode: buffer.contain ? Image.PreserveAspectFit : Image.PreserveAspectCrop
            asynchronous: true
            smooth: true
            clip: true
            opacity: buffer.activeSlot === 0 ? 1 : buffer.pendingSlot === 0 ? buffer.blend : 0
            z: buffer.pendingSlot === 0 ? 1 : 0
            onStatusChanged: buffer.loaded(0)
        }
        Image {
            id: second
            anchors.fill: parent
            fillMode: buffer.contain ? Image.PreserveAspectFit : Image.PreserveAspectCrop
            asynchronous: true
            smooth: true
            clip: true
            opacity: buffer.activeSlot === 1 ? 1 : buffer.pendingSlot === 1 ? buffer.blend : 0
            z: buffer.pendingSlot === 1 ? 1 : 0
            onStatusChanged: buffer.loaded(1)
        }
        NumberAnimation {
            id: fade
            target: buffer
            property: "blend"
            from: 0
            to: 1
            duration: Math.max(0, buffer.duration)
            easing.type: Easing.InOutCubic
            onFinished: buffer.commit()
        }
    }

    ArtBuffer {
        id: baseLayer
        anchors.fill: parent
        requestedUrl: root.baseUrl
        reduceMotion: root.reduceMotion
        duration: root.duration
        visible: root.baseReady
    }
    ArtBuffer {
        id: focusLayer
        anchors.fill: parent
        requestedUrl: root.focusUrl
        contain: root.containFocus
        reduceMotion: root.reduceMotion
        duration: root.duration
        opacity: root.enabled && root.focused && root.focusUrl.toString() !== "" && hasImage
            && failedUrl !== root.focusUrl.toString() ? 1 : 0
        Behavior on opacity {
            NumberAnimation {
                duration: root.reduceMotion ? 0 : Math.max(0, root.duration)
                easing.type: Easing.InOutCubic
            }
        }
    }
}
