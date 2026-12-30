pragma ComponentBehavior: Bound
import QtQuick
import "../GamepadFocus.js" as PadFocus

QtObject {
    id: router
    required property var shell
    required property var targets
    required property var haptics
    property string lastQuickDirection: ""
    property double lastQuickTime: 0
    property int quickRepeatCount: 0
    function press(code) {
        const directional=code.indexOf("BTN_DPAD_") === 0
        const before=shell.panel === "" ? String(shell.selectedId)+":"+(shell.homeState ? shell.homeState.pageX+":"+shell.homeState.pageY : "")
            : shell.panel === "library" ? targets.libraryView.folderIndex+":"+targets.libraryView.gameIndex : ""
        route(code)
        if (shell.gameOverlayOpen || shell.lockPreviewOpen) return
        if (directional) {
            const after=shell.panel === "" ? String(shell.selectedId)+":"+(shell.homeState ? shell.homeState.pageX+":"+shell.homeState.pageY : "")
                : shell.panel === "library" ? targets.libraryView.folderIndex+":"+targets.libraryView.gameIndex : ""
            haptics.pulse(before && before === after ? "limit" : "focus")
        } else if (code === "BTN_TL" || code === "BTN_TR") haptics.pulse("focus")
        else if (code === "BTN_SOUTH") haptics.pulse("confirm")
    }
    function route(code) {
        if (shell.librarySettingsOpen) { targets.librarySettings.gamepadPress(code); return }
        if (shell.libraryManagerOpen) { targets.libraryManager.gamepadPress(code); return }
        if (targets.libraryView.assetEditorOpen) { targets.libraryView.assetGamepadPress(code); return }
        if (shell.gameOverlayOpen) { targets.overlayPreview.navigate(code); return }
        if (shell.lockPreviewOpen && !targets.lockPreview.gamepadScope) { targets.lockPreview.gamepadPress(code); return }
        if (!shell.lockPreviewOpen && !shell.editorOpen && !shell.frameEditorOpen &&
                targets.internalApp) {
            if (targets.internalApp) targets.internalApp.gamepadPress(code)
            return
        }
        if (!shell.lockPreviewOpen && shell.panel === "system" && !shell.frameEditorOpen && !shell.editorOpen) { targets.systemCenter.gamepadPress(code); return }
        if (!shell.lockPreviewOpen && shell.panel === "notes" && !shell.editorOpen && !shell.frameEditorOpen) { targets.notesPanel.gamepadPress(code); return }
        if (!shell.lockPreviewOpen && !shell.editorOpen && !shell.frameEditorOpen && shell.panel === "status" &&
                (shell.statusPage === "overview" || shell.statusPage === "battery")) {
            const now=Date.now()
            if (code.indexOf("BTN_DPAD_") === 0) {
                quickRepeatCount=code === lastQuickDirection && now-lastQuickTime < 220 ? quickRepeatCount+1 : 0
                lastQuickDirection=code; lastQuickTime=now
            } else { quickRepeatCount=0; lastQuickDirection="" }
            targets.quickShade.gamepadPress(code,quickRepeatCount >= 2)
            return
        }
        if (!shell.lockPreviewOpen && !shell.editorOpen && !shell.frameEditorOpen && !shell.gameOverlayOpen &&
                (code === "BTN_TL" || code === "BTN_TR")) {
            const step = code === "BTN_TL" ? -1 : 1
            if (shell.panel === "" && !shell.editing) shell.goHomePage(step, 0)
            else if (shell.panel === "library" && !targets.libraryView.selected)
                targets.libraryView.selectFolder(targets.libraryView.folderIndex + step)
            else if (shell.panel === "library" && targets.libraryView.selected)
                targets.libraryView.stepTab(step)
            return
        }
        const directions = {BTN_DPAD_LEFT:[-1,0], BTN_DPAD_RIGHT:[1,0], BTN_DPAD_UP:[0,-1], BTN_DPAD_DOWN:[0,1]}
        const delta = directions[code]
        if (code === "BTN_EAST") {
            if (shell.lockPreviewOpen) targets.lockPreview.gamepadPress(code)
            else if (shell.frameEditorOpen) shell.frameEditorOpen = false
            else if (shell.editorOpen) shell.editorOpen = false
            else if (shell.padResizing) { shell.finishResize(true); shell.padResizing=false }
            else if (shell.editing && shell.shelfFocused) shell.shelfFocused=false
            else if (shell.panel === "library" && targets.libraryView.selected) {
                targets.libraryView.back(); targets.libraryView.forceActiveFocus(); return
            }
            else if (shell.panel === "library") shell.closeHostedApp()
            else if (shell.panel === "status") shell.closeStatus()
            else if (shell.panel !== "") shell.panel = ""
            else if (shell.editing) shell.setEditing(false)
            shell.forceActiveFocus()
            return
        }
        if (shell.lockPreviewOpen && code === "BTN_NORTH") { targets.lockPreview.gamepadPress(code); return }
        if (!shell.lockPreviewOpen && !shell.editorOpen && !shell.frameEditorOpen && shell.panel === "") {
            if (shell.editing && code === "BTN_WEST") {
                shell.shelfFocused=!shell.shelfFocused
                if (shell.shelfFocused) PadFocus.move(targets.homeShelf,0,1)
                else shell.forceActiveFocus()
                return
            }
            if (shell.editing && shell.shelfFocused) {
                if (delta) PadFocus.move(targets.homeShelf,delta[0],delta[1])
                else if (code === "BTN_SOUTH") PadFocus.activate(targets.homeShelf)
                return
            }
            if (shell.editing && code === "BTN_NORTH") {
                if (shell.padResizing) { shell.finishResize(false); shell.padResizing=false }
                else { shell.startResize(shell.selectedId); shell.padResizing=true }
                return
            }
            if (shell.editing && code === "BTN_START") { shell.padMoving=!shell.padMoving; return }
            if (shell.editing && code === "BTN_SOUTH") {
                if (shell.padResizing) { shell.finishResize(false); shell.padResizing=false }
                else { targets.gridEditor.tab="element"; shell.editorOpen=true }
                return
            }
            if (delta) shell.direction(delta[0], delta[1])
            else if (code === "BTN_SOUTH") shell.activate(shell.selectedId)
            else if (code === "BTN_NORTH") shell.openStatus()
            else if (code === "BTN_WEST") shell.setEditing(true)
            else if (code === "BTN_START") shell.setGameOverlay(true)
            return
        }
        if (shell.panel === "library" && !shell.editorOpen && !shell.frameEditorOpen) {
            if (delta) targets.libraryView.gamepadMove(delta[0], delta[1])
            else if (code === "BTN_SOUTH") targets.libraryView.gamepadAccept()
            else if (code === "BTN_WEST" && targets.libraryView.selected) targets.libraryView.favorite()
            else if (code === "BTN_NORTH" && targets.libraryView.selected) targets.libraryView.editAssets()
            else if (code === "BTN_NORTH" && !targets.libraryView.selected) shell.openLibraryManager("add")
            return
        }
        const scope = shell.lockPreviewOpen ? targets.lockPreview.gamepadScope :
            shell.frameEditorOpen ? targets.frameEditor : shell.editorOpen ? targets.gridEditor :
            shell.panel === "status" ? (targets.legacyShade || targets.quickShade) : shell.panel === "media" ? targets.mediaPopup : shell.panel === "library" ? targets.libraryView :
            shell.panel === "recent" ? targets.historyView : null
        if (!scope) return
        if (delta) {
            if (delta[0] && PadFocus.adjust(scope, delta[0])) return
            PadFocus.move(scope, delta[0], delta[1])
        } else if (code === "BTN_SOUTH") PadFocus.activate(scope)
    }
}
