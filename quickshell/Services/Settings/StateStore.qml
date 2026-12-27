import QtQuick
import Quickshell
import Quickshell.Io
import QtCore
import "../Palette.js" as Palette

Item {
    id: store
    visible: false
    property bool lockOnSleep: false
    property bool notificationServerEnabled: false
    property string updateChannel: "releases"
    property bool compactMedia: true
    property string unlockMode: "swipe"
    property string frameJson: ""
    property string layoutJson: ""
    property string notesText: ""
    property string libraryAssetsJson: "{}"
    property string libraryDefaultsJson: "{}"
    property int uiScalePercent: 100
    property bool reduceMotion: false
    property string themeSeed: Palette.defaultSeed
    property string appearance: ""
    property string backgroundUrl: ""
    property bool focusWallpaper: true
    property string dockJson: ""
    property bool useWallpaperColors: false
    property bool ready: false

    FileView {
        id: stateFile
        path: Quickshell.statePath("preferences.json")
        blockLoading: true
        printErrors: false
        onSaveFailed: function(error) { console.warn("Aster: could not save preferences", error) }
    }
    FileView {
        id: previousStateFile
        path: Quickshell.stateDir.replace(/[^/]+$/, Qt.md5(Quickshell.shellPath("shell.qml"))) + "/preferences.json"
        blockLoading: true
        printErrors: false
    }
    FileView {
        id: legacyFile
        path: StandardPaths.writableLocation(StandardPaths.GenericConfigLocation) + "/aster-shell.ini"
        blockLoading: true
        printErrors: false
    }
    function importLegacy(text) {
        let inCategory = false
        let imported = false
        const lines = text.split(/\r?\n/)
        for (const line of lines) {
            if (line.startsWith("[")) { inCategory = line.trim() === "[AsterShell]"; continue }
            if (!inCategory) continue
            const match = /^(layoutJson|notesText|themeSeed)=(.*)$/.exec(line)
            if (!match) continue
            let value = match[2]
            if (value.startsWith('"')) {
                try { value = JSON.parse(value) } catch (error) { continue }
            }
            if (match[1] === "layoutJson") layoutJson = value
            if (match[1] === "notesText") notesText = value
            if (match[1] === "themeSeed") themeSeed = value
            imported = true
        }
        return imported
    }
    Timer {
        id: saveTimer
        interval: 200
        onTriggered: store.flush()
    }
    function scheduleSave() {
        if (ready) saveTimer.restart()
    }
    function flush() {
        stateFile.setText(JSON.stringify({
            lockOnSleep: lockOnSleep,
            notificationServerEnabled: notificationServerEnabled,
            updateChannel: updateChannel,
            compactMedia: compactMedia,
            unlockMode: unlockMode,
            frameJson: frameJson,
            layoutJson: layoutJson,
            notesText: notesText,
            libraryAssetsJson: libraryAssetsJson,
            libraryDefaultsJson: libraryDefaultsJson,
            uiScalePercent: uiScalePercent,
            reduceMotion: reduceMotion,
            appearance: appearance,
            backgroundUrl: backgroundUrl,
            focusWallpaper: focusWallpaper,
            dockJson: dockJson,
            useWallpaperColors: useWallpaperColors,
            themeSeed: themeSeed
        }, null, 2))
    }
    onLockOnSleepChanged: scheduleSave()
    onNotificationServerEnabledChanged: scheduleSave()
    onUpdateChannelChanged: scheduleSave()
    onCompactMediaChanged: scheduleSave()
    onUnlockModeChanged: scheduleSave()
    onFrameJsonChanged: scheduleSave()
    onLayoutJsonChanged: scheduleSave()
    onNotesTextChanged: scheduleSave()
    onLibraryAssetsJsonChanged: scheduleSave()
    onLibraryDefaultsJsonChanged: scheduleSave()
    onUiScalePercentChanged: scheduleSave()
    onReduceMotionChanged: scheduleSave()
    onThemeSeedChanged: scheduleSave()
    onAppearanceChanged: scheduleSave()
    onBackgroundUrlChanged: scheduleSave()
    onFocusWallpaperChanged: scheduleSave()
    onDockJsonChanged: scheduleSave()
    onUseWallpaperColorsChanged: scheduleSave()
    Component.onCompleted: {
        let text = stateFile.text()
        let migratedState = false
        if (!text.length) {
            text = previousStateFile.text()
            migratedState = text.length > 0
        }
        if (text.length) {
            try {
                const data = JSON.parse(text)
                if (typeof data.lockOnSleep === "boolean") lockOnSleep = data.lockOnSleep
                if (typeof data.notificationServerEnabled === "boolean") notificationServerEnabled = data.notificationServerEnabled
                if (["releases","commits"].includes(data.updateChannel)) updateChannel = data.updateChannel
                if (typeof data.compactMedia === "boolean") compactMedia = data.compactMedia
                if (["swipe","buttons"].includes(data.unlockMode)) unlockMode = data.unlockMode
                if (typeof data.frameJson === "string") frameJson = data.frameJson
                if (typeof data.layoutJson === "string") layoutJson = data.layoutJson
                if (typeof data.notesText === "string") notesText = data.notesText
                if (typeof data.libraryAssetsJson === "string") libraryAssetsJson = data.libraryAssetsJson
                if (typeof data.libraryDefaultsJson === "string") libraryDefaultsJson = data.libraryDefaultsJson
                if (typeof data.uiScalePercent === "number" && isFinite(data.uiScalePercent))
                    uiScalePercent = Math.max(80,Math.min(140,Math.round(data.uiScalePercent)))
                if (typeof data.reduceMotion === "boolean") reduceMotion = data.reduceMotion
                if (["amoled", "dark", "light"].includes(data.appearance)) appearance = data.appearance
                if (typeof data.backgroundUrl === "string") backgroundUrl = data.backgroundUrl
                if (typeof data.focusWallpaper === "boolean") focusWallpaper = data.focusWallpaper
                if (typeof data.dockJson === "string") dockJson = data.dockJson
                if (typeof data.useWallpaperColors === "boolean") useWallpaperColors = data.useWallpaperColors
                if (typeof data.themeSeed === "string") themeSeed = data.themeSeed
            } catch (error) {
                console.warn("Aster: invalid preferences, using defaults", error)
            }
        }
        const migrated = migratedState || (!text.length && importLegacy(legacyFile.text()))
        ready = true
        if (migrated) flush()
    }
    Component.onDestruction: if (saveTimer.running) flush()
}
