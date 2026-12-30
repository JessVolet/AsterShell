pragma ComponentBehavior: Bound
import QtQuick
import "InternalApps.js" as Apps
import "../Services/NavigationMotion.js" as Motion
import "../Services/GamepadFocus.js" as Pad
import "../Widgets"

// The frame remains in SessionWindow. Only the selected trusted app is loaded.
Item {
    id: host
    required property var shellRoot
    required property var theme
    required property var backend
    required property var software
    required property var preferences
    property var frameSettings: ({})
    property Item xrayBackdrop
    property Item surfaceBackdrop
    property var frameDockRegistry
    readonly property var descriptor: {
        const app = Apps.descriptor(shellRoot.contentPanel)
        return app && app.lifecycle === "hosted" ? app : null
    }
    readonly property var app: loader.item
    readonly property bool connectedHeader: !!descriptor && ["clock","software","applications"].includes(descriptor.id)
    readonly property real frameHeadingRight: connectedHeader ? heading.x + heading.width + 12 : 0
    readonly property real frameActionsLeft: connectedHeader && !(descriptor && descriptor.id === "software")
        ? headerActions.x - 12 : 0
    property bool recentSoftwareNotice: false
    readonly property var appFrameActions: app && app.frameActions ? app.frameActions : []
    readonly property bool showDownloads: connectedHeader &&
        (descriptor.id !== "software" && (host.software.busy || recentSoftwareNotice))
    readonly property var headerActionsModel: (showDownloads
        ? [{id:"software-activity", label:host.software.busy ? "Descargas · En curso" : "Descargas", icon:"download"}] : [])
        .concat(appFrameActions)
    Connections {
        target: host.software
        function onNoticeSerialChanged() { host.recentSoftwareNotice=true; noticeTimer.restart() }
    }
    Timer { id: noticeTimer; interval: 5000; onTriggered: host.recentSoftwareNotice=false }
    function runFrameAction(actionId) {
        if (actionId === "software-activity") {
            if (descriptor && descriptor.id === "software" && app && app.openActivity)
                app.openActivity()
            else {
                software.requestActivity()
                shellRoot.openHosted("software")
            }
        } else if (app && typeof app.frameAction === "function") app.frameAction(actionId)
    }
    visible: !!descriptor && shellRoot.contentProgress > 0
    onVisibleChanged: if (visible && app && typeof app.focusContent === "function") app.focusContent()
    opacity: shellRoot.contentProgress
    scale: Motion.screenScale(shellRoot.contentProgress,preferences.reduceMotion)
    function loadApp() {
        loader.source = ""
        if (!descriptor) return
        const props = {
            theme:host.theme, backend:host.backend, software:host.software
        }
        if (["clock","software","applications"].includes(descriptor.id))
            Object.assign(props, {reduceMotion:host.preferences.reduceMotion, navigationScope:host,
                frameDockRegistry:host.frameDockRegistry,
                frameSettings:Qt.binding(function() { return host.frameSettings }),
                xrayBackdrop:Qt.binding(function() { return host.xrayBackdrop }),
                surfaceBackdrop:Qt.binding(function() { return host.surfaceBackdrop })})
        if (descriptor.id === "clock") props.clockService=host.shellRoot.clockService
        if (descriptor.id === "software") props.preferences=host.preferences
        loader.setSource(Qt.resolvedUrl(descriptor.source), props)
    }
    onDescriptorChanged: loadApp()
    Component.onCompleted: loadApp()
    Loader {
        id: loader
        anchors.fill: parent
        anchors.margins: host.connectedHeader ? 48 : 24
        anchors.topMargin: host.connectedHeader ? 150 : 60
        anchors.bottomMargin: host.connectedHeader ? (host.app && host.app.frameCompactFooter ? 68 : 76) : 32
        clip: true
        onLoaded: if (host.app && typeof host.app.focusContent === "function") host.app.focusContent()
    }
    Row {
        id: heading
        visible: host.connectedHeader
        x: 60; y: 92; height: 40; spacing: 14
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: host.app && host.app.frameTitle !== undefined ? host.app.frameTitle :
                host.descriptor ? host.descriptor.title : ""
            width: Math.min(implicitWidth, 360)
            elide: Text.ElideRight
            color: host.theme.colors.on_surface
            font.pixelSize: 26; font.weight: Font.Bold
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: host.app && host.app.frameSubtitle !== undefined ? host.app.frameSubtitle :
                (host.descriptor && host.descriptor.id === "software" ? "Get Software" : "Hora y tiempo")
            color: host.theme.colors.on_surface_variant
            font.pixelSize: 17
        }
    }
    // Actions and Close share the right-hand extension of the Frame contour.
    Row {
        id: headerActions
        visible: host.connectedHeader
        anchors.right: parent.right
        anchors.rightMargin: 60
        y: 90
        spacing: 8
        Repeater {
            model: host.app && host.app.frameTabs ? host.app.frameTabs : []
            delegate: ActionChip {
                required property var modelData
                required property int index
                theme: host.theme
                label: modelData.label
                icon: modelData.icon || ""
                checked: host.app && host.app.frameTab === index
                onTriggered: host.app.frameSelectTab(index)
            }
        }
        Repeater {
            model: host.headerActionsModel
            delegate: ActionChip {
                required property var modelData
                theme: host.theme
                label: modelData.label
                icon: modelData.icon || ""
                onTriggered: host.runFrameAction(modelData.id)
            }
        }
        ActionChip {
            id: closeChip
            visible: !!host.descriptor && host.descriptor.id !== "software"
            theme: host.theme; label: "Cerrar"
            onTriggered: host.shellRoot.closeHostedApp()
        }
    }
    // Each hosted app supplies the hints for its current view. The same
    // measured surface drives both the visible footer and the Frame contour.
    FrameFooter {
        id: frameFooter
        visible: host.connectedHeader
        x: 60; y: parent.height - (host.app && host.app.frameCompactFooter ? 56 : 60)
        theme: host.theme
        compact: !!host.app && !!host.app.frameCompactFooter
        reduceMotion: host.preferences.reduceMotion
        maxWidth: Math.max(0,host.width-120)
        hints: host.app && host.app.frameFooterHints ? host.app.frameFooterHints : [
            {key:"✥",label:"Navegar"}, {key:"A",label:"Abrir",priority:2},
            {key:"B",label:"Volver",priority:3}
        ]
    }
    FrameDock {
        registry: host.frameDockRegistry
        target: frameFooter
        side: "bottom"
        maxGap: 36
        padding: host.app && host.app.frameCompactFooter ? 4 : 8
        enabled: host.connectedHeader && host.visible
    }
    Keys.onPressed: function(event) {
        // Events from the header can reach the host without entering the app.
        if (!host.connectedHeader || !Pad.targets(headerActions).some(function(item) { return item.activeFocus })) return
        const d={ [Qt.Key_Left]:[-1,0], [Qt.Key_Right]:[1,0],
            [Qt.Key_Up]:[0,-1], [Qt.Key_Down]:[0,1] }[event.key]
        if (d) { Pad.move(host,d[0],d[1]); event.accepted=true }
        else if (event.key === Qt.Key_Escape) {
            if (host.app && typeof host.app.gamepadPress === "function") host.app.gamepadPress("BTN_EAST")
            else host.shellRoot.closeHostedApp()
            event.accepted=true
        }
    }
    Connections {
        target: loader.item
        ignoreUnknownSignals: true
        function onLaunchRequested(id) { host.shellRoot.openAction("launch",{desktopId:id}) }
        function onDestinationRequested(destination) { host.shellRoot.openAction(destination,{}) }
        function onStoreRequested(entry) {
            host.software.requestEntry(entry)
            host.shellRoot.openHosted("software")
        }
        function onPinRequested(entry) {
            const type=entry.destination ? entry.destination : "application"
            const options=entry.destination ? null : {
                title:entry.name, desktopId:entry.id, iconUrl:entry.iconUrl || "", action:"launch"
            }
            if (host.shellRoot.addHomeItem(type,options)) host.shellRoot.notify("Enlace añadido a Inicio.")
        }
        function onCloseRequested() { host.shellRoot.closeHostedApp() }
    }
}
