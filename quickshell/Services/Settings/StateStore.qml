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
    property bool clockTwelveHour: false
    property bool clockSeconds: false
    property string clockAlarmsJson: "[]"
    property string softwareReviewsJson: "{}"
    property bool brightnessOsdEnabled: true
    property bool profileOsdEnabled: true
    property bool volumeOsdEnabled: true
    property int volumeOsdDurationMs: 1800
    property string unlockMode: "swipe"
    property string frameJson: ""
    property string layoutJson: ""
    property string notesText: ""
    property string libraryAssetsJson: "{}"
    property string libraryDefaultsJson: "{}"
    property int uiScalePercent: 100
    property string keyboardPosition: "{}"
    property bool reduceMotion: false
    property bool audioReactive: false
    property bool gamepadDebug: false
    property bool hapticsEnabled: false
    property int hapticsIntensity: 60
    property bool aquaEnabled: false
    property string themeSeed: Palette.defaultSeed
    property string appearance: ""
    property string backgroundUrl: ""
    property bool focusWallpaper: true
    property string dockJson: ""
    property string controlCenterOrderJson: "[]"
    property bool doNotDisturb: false
    property string islandActivitiesJson: "[]"
    property string notificationRulesJson: "{}"
    property bool useWallpaperColors: false
    property bool miniFrameEnabled: true
    property int miniFrameThickness: 8
    property int miniFrameRadius: 24
    property int miniFrameOpacity: 100
    property bool niriLayoutManaged: false
    property int niriGaps: 8
    property int niriBorderWidth: 2
    property int niriCornerRadius: 16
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
            clockTwelveHour: clockTwelveHour,
            clockSeconds: clockSeconds,
            clockAlarmsJson: clockAlarmsJson,
            softwareReviewsJson: softwareReviewsJson,
            brightnessOsdEnabled: brightnessOsdEnabled,
            profileOsdEnabled: profileOsdEnabled,
            volumeOsdEnabled: volumeOsdEnabled,
            volumeOsdDurationMs: volumeOsdDurationMs,
            unlockMode: unlockMode,
            frameJson: frameJson,
            layoutJson: layoutJson,
            notesText: notesText,
            libraryAssetsJson: libraryAssetsJson,
            libraryDefaultsJson: libraryDefaultsJson,
            uiScalePercent: uiScalePercent,
            keyboardPosition: keyboardPosition,
            reduceMotion: reduceMotion,
            audioReactive: audioReactive,
            gamepadDebug: gamepadDebug,
            hapticsEnabled: hapticsEnabled,
            hapticsIntensity: hapticsIntensity,
            aquaEnabled: aquaEnabled,
            appearance: appearance,
            backgroundUrl: backgroundUrl,
            focusWallpaper: focusWallpaper,
            dockJson: dockJson,
            controlCenterOrderJson: controlCenterOrderJson,
            doNotDisturb: doNotDisturb,
            islandActivitiesJson: islandActivitiesJson,
            notificationRulesJson: notificationRulesJson,
            useWallpaperColors: useWallpaperColors,
            miniFrameEnabled: miniFrameEnabled,
            miniFrameThickness: miniFrameThickness,
            miniFrameRadius: miniFrameRadius,
            miniFrameOpacity: miniFrameOpacity,
            niriLayoutManaged: niriLayoutManaged,
            niriGaps: niriGaps,
            niriBorderWidth: niriBorderWidth,
            niriCornerRadius: niriCornerRadius,
            themeSeed: themeSeed
        }, null, 2))
    }
    onLockOnSleepChanged: scheduleSave()
    onControlCenterOrderJsonChanged: scheduleSave()
    onDoNotDisturbChanged: scheduleSave()
    onNotificationRulesJsonChanged: scheduleSave()
    onNotificationServerEnabledChanged: scheduleSave()
    onUpdateChannelChanged: scheduleSave()
    onCompactMediaChanged: scheduleSave()
    onClockTwelveHourChanged: scheduleSave()
    onClockSecondsChanged: scheduleSave()
    onClockAlarmsJsonChanged: scheduleSave()
    onSoftwareReviewsJsonChanged: scheduleSave()
    onIslandActivitiesJsonChanged: scheduleSave()
    onBrightnessOsdEnabledChanged: scheduleSave()
    onProfileOsdEnabledChanged: scheduleSave()
    onVolumeOsdEnabledChanged: scheduleSave()
    onVolumeOsdDurationMsChanged: scheduleSave()
    onUnlockModeChanged: scheduleSave()
    onFrameJsonChanged: scheduleSave()
    onLayoutJsonChanged: scheduleSave()
    onNotesTextChanged: scheduleSave()
    onLibraryAssetsJsonChanged: scheduleSave()
    onLibraryDefaultsJsonChanged: scheduleSave()
    onUiScalePercentChanged: scheduleSave()
    onKeyboardPositionChanged: scheduleSave()
    onReduceMotionChanged: scheduleSave()
    onAudioReactiveChanged: scheduleSave()
    onGamepadDebugChanged: scheduleSave()
    onHapticsEnabledChanged: scheduleSave()
    onHapticsIntensityChanged: scheduleSave()
    onAquaEnabledChanged: scheduleSave()
    onThemeSeedChanged: scheduleSave()
    onAppearanceChanged: scheduleSave()
    onBackgroundUrlChanged: scheduleSave()
    onFocusWallpaperChanged: scheduleSave()
    onDockJsonChanged: scheduleSave()
    onUseWallpaperColorsChanged: scheduleSave()
    onMiniFrameEnabledChanged: scheduleSave()
    onMiniFrameThicknessChanged: scheduleSave()
    onMiniFrameRadiusChanged: scheduleSave()
    onMiniFrameOpacityChanged: scheduleSave()
    onNiriLayoutManagedChanged: scheduleSave()
    onNiriGapsChanged: scheduleSave()
    onNiriBorderWidthChanged: scheduleSave()
    onNiriCornerRadiusChanged: scheduleSave()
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
                if (typeof data.softwareReviewsJson === "string") softwareReviewsJson = data.softwareReviewsJson
                if (typeof data.lockOnSleep === "boolean") lockOnSleep = data.lockOnSleep
                if (typeof data.notificationServerEnabled === "boolean") notificationServerEnabled = data.notificationServerEnabled
                if (["releases","commits"].includes(data.updateChannel)) updateChannel = data.updateChannel
                if (typeof data.compactMedia === "boolean") compactMedia = data.compactMedia
                if (typeof data.clockTwelveHour === "boolean") clockTwelveHour = data.clockTwelveHour
                if (typeof data.clockSeconds === "boolean") clockSeconds = data.clockSeconds
                if (typeof data.brightnessOsdEnabled === "boolean") brightnessOsdEnabled = data.brightnessOsdEnabled
                if (typeof data.profileOsdEnabled === "boolean") profileOsdEnabled = data.profileOsdEnabled
                if (typeof data.volumeOsdEnabled === "boolean") volumeOsdEnabled = data.volumeOsdEnabled
                if (typeof data.volumeOsdDurationMs === "number" && isFinite(data.volumeOsdDurationMs))
                    volumeOsdDurationMs = Math.max(500, Math.min(5000, Math.round(data.volumeOsdDurationMs)))
                if (["swipe","buttons"].includes(data.unlockMode)) unlockMode = data.unlockMode
                if (typeof data.frameJson === "string") frameJson = data.frameJson
                if (typeof data.layoutJson === "string") layoutJson = data.layoutJson
                if (typeof data.notesText === "string") notesText = data.notesText
                if (typeof data.libraryAssetsJson === "string") libraryAssetsJson = data.libraryAssetsJson
                if (typeof data.libraryDefaultsJson === "string") libraryDefaultsJson = data.libraryDefaultsJson
                if (typeof data.uiScalePercent === "number" && isFinite(data.uiScalePercent))
                    uiScalePercent = Math.max(80,Math.min(140,Math.round(data.uiScalePercent)))
                if (typeof data.keyboardPosition === "string" && data.keyboardPosition.length < 200)
                    keyboardPosition = data.keyboardPosition
                if (typeof data.reduceMotion === "boolean") reduceMotion = data.reduceMotion
                if (typeof data.audioReactive === "boolean") audioReactive = data.audioReactive
                if (typeof data.gamepadDebug === "boolean") gamepadDebug = data.gamepadDebug
                if (typeof data.hapticsEnabled === "boolean") hapticsEnabled = data.hapticsEnabled
                if (typeof data.hapticsIntensity === "number" && isFinite(data.hapticsIntensity))
                    hapticsIntensity = Math.max(0,Math.min(100,Math.round(data.hapticsIntensity)))
                if (typeof data.aquaEnabled === "boolean") aquaEnabled = data.aquaEnabled
                if (["amoled", "dark", "light"].includes(data.appearance)) appearance = data.appearance
                if (typeof data.backgroundUrl === "string") backgroundUrl = data.backgroundUrl
                if (typeof data.focusWallpaper === "boolean") focusWallpaper = data.focusWallpaper
                if (typeof data.dockJson === "string") dockJson = data.dockJson
                if (typeof data.controlCenterOrderJson === "string") controlCenterOrderJson = data.controlCenterOrderJson
                if (typeof data.doNotDisturb === "boolean") doNotDisturb = data.doNotDisturb
                if (typeof data.islandActivitiesJson === "string" && data.islandActivitiesJson.length <= 4000)
                    islandActivitiesJson = data.islandActivitiesJson
                if (typeof data.notificationRulesJson === "string" && data.notificationRulesJson.length <= 30000)
                    notificationRulesJson = data.notificationRulesJson
                if (typeof data.useWallpaperColors === "boolean") useWallpaperColors = data.useWallpaperColors
                if (typeof data.miniFrameEnabled === "boolean") miniFrameEnabled = data.miniFrameEnabled
                if (typeof data.miniFrameThickness === "number" && isFinite(data.miniFrameThickness))
                    miniFrameThickness = Math.max(0, Math.min(28, Math.round(data.miniFrameThickness)))
                if (typeof data.miniFrameRadius === "number" && isFinite(data.miniFrameRadius))
                    miniFrameRadius = Math.max(0, Math.min(48, Math.round(data.miniFrameRadius)))
                if (typeof data.miniFrameOpacity === "number" && isFinite(data.miniFrameOpacity))
                    miniFrameOpacity = Math.max(20, Math.min(100, Math.round(data.miniFrameOpacity)))
                if (typeof data.niriLayoutManaged === "boolean") niriLayoutManaged = data.niriLayoutManaged
                if (typeof data.niriGaps === "number" && isFinite(data.niriGaps))
                    niriGaps = Math.max(0, Math.min(32, Math.round(data.niriGaps)))
                if (typeof data.niriBorderWidth === "number" && isFinite(data.niriBorderWidth))
                    niriBorderWidth = Math.max(0, Math.min(8, Math.round(data.niriBorderWidth)))
                if (typeof data.niriCornerRadius === "number" && isFinite(data.niriCornerRadius))
                    niriCornerRadius = Math.max(0, Math.min(32, Math.round(data.niriCornerRadius)))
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
