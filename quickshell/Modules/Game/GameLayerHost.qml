pragma ComponentBehavior: Bound
import QtQuick

// The Wayland overlay is a separate window. Keep its lifetime out of the shell.
Item {
    id: host
    visible: false
    required property var owner
    required property var theme
    required property var backend
    required property var systemData
    required property bool enabledForSession
    property bool opened: false
    property bool reduceMotion: false
    property int motionMs: 250
    property int uiScalePercent: 100
    property var overlayWindow: null
    readonly property bool available: !!overlayWindow
    signal closeRequested()
    signal captureRequested()

    function syncLayer() {
        if (!enabledForSession) {
            if (overlayWindow) { overlayWindow.destroy(); overlayWindow = null }
            return
        }
        if (overlayWindow) return
        const component = Qt.createComponent(Qt.resolvedUrl("./GameOverlayWindow.qml"))
        if (component.status === Component.Ready) {
            overlayWindow = component.createObject(owner, {
                theme: Qt.binding(function() { return host.theme }),
                backend: Qt.binding(function() { return host.backend }),
                systemData: Qt.binding(function() { return host.systemData }),
                reduceMotion: Qt.binding(function() { return host.reduceMotion }),
                motionMs: Qt.binding(function() { return host.motionMs }),
                uiScalePercent: Qt.binding(function() { return host.uiScalePercent }),
                opened: Qt.binding(function() { return host.opened })
            })
            if (overlayWindow) {
                overlayWindow.closeRequested.connect(host.closeRequested)
                overlayWindow.captureRequested.connect(host.captureRequested)
            }
        }
        if (!overlayWindow) console.warn("Aster: overlay Wayland:", component.errorString())
    }
    onEnabledForSessionChanged: Qt.callLater(syncLayer)
    Component.onCompleted: syncLayer()
    Component.onDestruction: if (overlayWindow) overlayWindow.destroy()
}
