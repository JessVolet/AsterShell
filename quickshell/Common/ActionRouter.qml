pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import "../Modules/InternalApps.js" as Apps

QtObject {
    id: router
    required property var shell
    required property var settings
    required property var theme
    required property var backend
    required property var targets

    function configureElement() {
        shell.setEditing(true)
        shell.editorOpen = true
        targets.gridEditor.tab = "element"
    }

    function systemCommand(command, value) {
        switch (command) {
        case "mode": shell.setMode(value); break
        case "theme": shell.setTheme(value, theme.mode); break
        case "wallpaper": targets.wallpaperPicker.open(); break
        case "wallpaperColors":
            settings.useWallpaperColors = value
            shell.applyPalette(theme.mode)
            break
        case "clearWallpaper":
            settings.backgroundUrl = ""
            settings.useWallpaperColors = false
            shell.applyPalette(theme.mode)
            break
        case "fullscreen": targets.window.fullscreen = !targets.window.fullscreen; break
        case "frame": shell.openSystem("appearance:surfaces"); break
        case "home": shell.setEditing(true); break
        case "lock": shell.panel = ""; shell.lockPreviewOpen = true; break
        case "lockSession": targets.sleepLock.lockSession(); break
        case "libraryAssets": shell.openLibrarySettings(); break
        case "library": shell.openHosted("library"); break
        }
    }

    function open(action, payload) {
        if (!action) return
        const app = Apps.descriptor(action)
        if (app && (app.lifecycle === "hosted" || app.lifecycle === "resident") && action !== "notes") {
            shell.openHosted(action)
            return
        }
        const sections = {
            settings: "appearance", audio: "audio", connections: "network",
            battery: "power", vault: "vault", layout: "appearance"
        }
        if (Object.prototype.hasOwnProperty.call(sections, action)) {
            shell.openSystem(sections[action])
            return
        }
        switch (action) {
        case "configure": configureElement(); return
        case "status": shell.openStatus(); return
        case "calendar": shell.openStatus(action); return
        case "media":
            shell.panel = "media"
            targets.mediaPopup.forceActiveFocus()
            return
        case "launchGame": {
            const game = backend.catalog.find(function(g) {
                return String(g.id) === String((payload || {}).gameId)
            })
            const error = backend.launchGame(game)
            if (error) shell.notify(error)
            return
        }
        case "launch": {
            if (backend.isolated) {
                shell.notify("En la sesión aislada, abre juegos desde la biblioteca de Dconsole.")
                return
            }
            const app = payload && payload.desktopId ? String(payload.desktopId) : ""
            if (/^[A-Za-z0-9][A-Za-z0-9._-]*$/.test(app)) {
                const executable = Quickshell.env("VSHELL_EXECUTABLE") || ""
                targets.launchProcess.command = executable
                    ? (Quickshell.env("NIRI_SOCKET")
                       ? [executable, "helper", "workspace", "app", app]
                       : [executable, "helper", "desktop", "launch", app])
                    : ["gtk-launch", app]
                targets.launchProcess.running = true
            } else configureElement()
            return
        }
        case "photos":
        case "friends": configureElement(); return
        }
        shell.panel = action
    }
}
