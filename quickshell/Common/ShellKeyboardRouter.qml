pragma ComponentBehavior: Bound
import QtQuick
import "../Services/GamepadFocus.js" as Pad

// Resolves global shortcuts before forwarding input to the active surface.
QtObject {
    id: router
    required property var shell
    required property var window
    required property var targets

    function handleKey(key, repeat) {
        const s = shell
        const t = targets
        // The overlay owns input while visible, even when a system page is underneath.
        // Keep modal editors and the lock preview in control of their own input.
        if (!s.lockPreviewOpen && !s.frameEditorOpen && !s.editorOpen &&
                !s.librarySettingsOpen && !s.libraryManagerOpen && !t.libraryView.assetEditorOpen) {
            if (key === Qt.Key_F9) {
                s.setGameOverlay(!s.gameOverlayOpen)
                return true
            }
            if (s.gameOverlayOpen) {
                if (key !== Qt.Key_Escape) return false
                s.setGameOverlay(false)
                return true
            }
            if (key === Qt.Key_F10 && !s.editing) {
                if (s.panel === "status" && (s.statusPage === "overview" || s.statusPage === "battery")) s.closeStatus()
                else s.openStatus("overview")
                return true
            }
        }
        if (s.editing && t.homeShelf.searchFocused && key !== Qt.Key_Escape && key !== Qt.Key_Tab)
            return false
        if (!s.lockPreviewOpen && s.panel === "system" && !s.librarySettingsOpen && !s.libraryManagerOpen && !t.libraryView.assetEditorOpen)
            return t.systemCenter.handleKey(key)
        if (!s.lockPreviewOpen && s.panel === "notes" && t.notesPanel && t.notesPanel.keyboardOpen) return false
        if (s.librarySettingsOpen || t.libraryView.assetEditorOpen) return false
        if (s.libraryManagerOpen) {
            if (key !== Qt.Key_Escape) return false
            t.libraryManager.back()
            return true
        }
        if (s.lockPreviewOpen) return false
        if (s.panel === "status" && (s.statusPage === "overview" || s.statusPage === "battery") && t.quickShade)
            return t.quickShade.handleKey(key,repeat)
        if (s.frameEditorOpen || s.editorOpen) {
            if (key !== Qt.Key_Escape) return false
            if (s.frameEditorOpen) s.frameEditorOpen = false
            else s.editorOpen = false
            s.forceActiveFocus()
            return true
        }
        if (key === Qt.Key_F11) {
            window.fullscreen = !window.fullscreen
            return true
        }
        if (s.panel === "clock" && t.internalApp) {
            const codes={ [Qt.Key_Left]:"BTN_DPAD_LEFT", [Qt.Key_Right]:"BTN_DPAD_RIGHT",
                [Qt.Key_Up]:"BTN_DPAD_UP", [Qt.Key_Down]:"BTN_DPAD_DOWN",
                [Qt.Key_Return]:"BTN_SOUTH", [Qt.Key_Enter]:"BTN_SOUTH", [Qt.Key_Space]:"BTN_SOUTH" }
            if (codes[key]) { t.internalApp.gamepadPress(codes[key]); return true }
        }
        if (t.internalApp && key === Qt.Key_Escape) {
            if (t.internalApp) t.internalApp.gamepadPress("BTN_EAST")
            else s.closeHostedApp()
            return true
        }
        if (s.panel === "software" && key === Qt.Key_Backspace) return false
        if (key === Qt.Key_Escape || (key === Qt.Key_Backspace && s.panel !== "notes")) {
            if (s.panel === "library" && t.libraryView.selected) {
                t.libraryView.back()
                t.libraryView.forceActiveFocus()
            } else if (s.panel === "library") {
                s.closeHostedApp()
            } else if (s.panel !== "") {
                s.panel = ""
                s.forceActiveFocus()
            } else if (s.padResizing) {
                s.finishResize(true)
                s.padResizing = false
            } else if (s.editing) s.setEditing(false)
            return true
        }
        if (s.panel !== "") return false
        if (s.editing && key === Qt.Key_Tab) {
            s.shelfFocused = !s.shelfFocused
            if (s.shelfFocused) Pad.move(t.homeShelf, 0, 1)
            else s.forceActiveFocus()
        } else if (s.editing && key === Qt.Key_R) {
            if (s.padResizing) {
                s.finishResize(false)
                s.padResizing = false
            } else {
                s.startResize(s.selectedId)
                s.padResizing = true
            }
        } else if (s.editing && key === Qt.Key_M) s.padMoving = !s.padMoving
        else if (s.editing && s.shelfFocused && key === Qt.Key_Up) Pad.move(t.homeShelf, 0, -1)
        else if (s.editing && s.shelfFocused && key === Qt.Key_Down) Pad.move(t.homeShelf, 0, 1)
        else if (s.editing && s.shelfFocused && key === Qt.Key_Left) Pad.move(t.homeShelf, -1, 0)
        else if (s.editing && s.shelfFocused && key === Qt.Key_Right) Pad.move(t.homeShelf, 1, 0)
        else if (s.editing && s.shelfFocused && (key === Qt.Key_Return || key === Qt.Key_Enter)) Pad.activate(t.homeShelf)
        else if (key === Qt.Key_Left) s.direction(-1, 0)
        else if (key === Qt.Key_Right) s.direction(1, 0)
        else if (key === Qt.Key_Up) s.direction(0, -1)
        else if (key === Qt.Key_Down) s.direction(0, 1)
        else if (key === Qt.Key_Return || key === Qt.Key_Enter || key === Qt.Key_Space) {
            if (s.editing && s.padResizing) {
                s.finishResize(false)
                s.padResizing = false
            } else if (s.editing) {
                t.gridEditor.tab = "element"
                s.editorOpen = true
            } else s.activate(s.selectedId)
        } else if (key === Qt.Key_E) s.setEditing(!s.editing)
        else return false
        return true
    }
}
