pragma ComponentBehavior: Bound
import QtQuick
import Qt.labs.folderlistmodel
import Quickshell

// Keep file selection in the shell scene. Native dialog helpers can create a
// second platform window while the compositor is handling shell focus.
FocusScope {
    id: picker
    required property var theme
    property url selectedFile
    property int selectedIndex: -1
    property int toolbarIndex: 0
    signal accepted()
    signal rejected()
    visible: false
    focus: visible

    function homeUrl() {
        const home = Quickshell.env("HOME") || "/"
        return "file://" + home.split("/").map(encodeURIComponent).join("/")
    }
    function open() {
        selectedFile = ""
        selectedIndex = -1
        toolbarIndex = 0
        folders.folder = homeUrl()
        visible = true
        forceActiveFocus()
        console.info("V-Shell wallpaper picker: open")
    }
    function close() {
        visible = false
        rejected()
        console.info("V-Shell wallpaper picker: close")
    }
    function enterFolder(index) {
        if (index < 0 || index >= folders.count) return
        if (folders.isFolder(index)) {
            folders.folder = folders.get(index, "fileUrl")
            selectedIndex = -1
            toolbarIndex = 0
            grid.positionViewAtBeginning()
        } else {
            selectedFile = folders.get(index, "fileUrl")
            console.info("V-Shell wallpaper picker: selected image")
            visible = false
            accepted()
        }
    }
    function handleKey(key) {
        if (key === Qt.Key_Escape || key === Qt.Key_Backspace) { close(); return true }
        if (key === Qt.Key_Tab) {
            toolbarIndex = (toolbarIndex+1)%3
            if (toolbarIndex === 2 && selectedIndex < 0 && folders.count > 0) selectedIndex = 0
            return true
        }
        if (key === Qt.Key_Return || key === Qt.Key_Enter || key === Qt.Key_Space) {
            if (toolbarIndex === 0) { folders.folder = homeUrl(); selectedIndex = -1 }
            else if (toolbarIndex === 1) { folders.folder = folders.parentFolder; selectedIndex = -1 }
            else enterFolder(selectedIndex)
            return true
        }
        const dx = key === Qt.Key_Left ? -1 : key === Qt.Key_Right ? 1 : 0
        const dy = key === Qt.Key_Up ? -1 : key === Qt.Key_Down ? 1 : 0
        if (!dx && !dy) return false
        if (toolbarIndex < 2 && !dy) toolbarIndex = Math.max(0, Math.min(1, toolbarIndex+dx))
        else if (dy < 0 && (selectedIndex < grid.columns || toolbarIndex < 2)) toolbarIndex = 0
        else {
            toolbarIndex = 2
            selectedIndex = Math.max(0, Math.min(folders.count-1,
                selectedIndex < 0 ? 0 : selectedIndex+dx+dy*grid.columns))
            grid.positionViewAtIndex(selectedIndex, GridView.Contain)
        }
        return true
    }
    function gamepadPress(code) {
        const keys = {BTN_EAST:Qt.Key_Escape, BTN_SOUTH:Qt.Key_Return,
            BTN_DPAD_LEFT:Qt.Key_Left, BTN_DPAD_RIGHT:Qt.Key_Right,
            BTN_DPAD_UP:Qt.Key_Up, BTN_DPAD_DOWN:Qt.Key_Down}
        if (keys[code] !== undefined) handleKey(keys[code])
    }

    FolderListModel {
        id: folders
        showDirs: true
        showDirsFirst: true
        showDotAndDotDot: false
        showOnlyReadable: true
        nameFilters: ["*.png", "*.jpg", "*.jpeg", "*.webp", "*.bmp", "*.avif",
                      "*.PNG", "*.JPG", "*.JPEG", "*.WEBP", "*.BMP", "*.AVIF"]
        onStatusChanged: if (status === FolderListModel.Ready && picker.visible)
            console.info("V-Shell wallpaper picker: directory ready, entries", count)
    }
    Rectangle {
        anchors.fill: parent
        color: Qt.alpha(picker.theme.colors.scrim, 0.65)
        MouseArea { anchors.fill: parent; onClicked: picker.close() }
    }
    Rectangle {
        id: card
        anchors.centerIn: parent
        width: Math.min(parent.width-32, 760)
        height: Math.min(parent.height-32, 560)
        radius: 24
        color: picker.theme.colors.surface
        border.color: picker.theme.colors.outline_variant
        MouseArea { anchors.fill: parent }
        Column {
            anchors.fill: parent
            anchors.margins: 20
            spacing: 12
            Row {
                width: parent.width
                Text {
                    width: parent.width-44
                    text: "Elegir fondo"
                    color: picker.theme.colors.on_surface
                    font.pixelSize: 26; font.weight: Font.DemiBold
                }
                Rectangle {
                    width: 36; height: 36; radius: 18
                    color: picker.theme.colors.surface_container
                    Text { anchors.centerIn: parent; text: "×"; font.pixelSize: 22; color: picker.theme.colors.on_surface }
                    MouseArea { anchors.fill: parent; onClicked: picker.close() }
                }
            }
            Row {
                spacing: 8
                Repeater {
                    model: ["Inicio", "Carpeta superior"]
                    delegate: Rectangle {
                        id: tool
                        required property string modelData
                        required property int index
                        width: label.implicitWidth+24; height: 36; radius: 18
                        color: picker.toolbarIndex === index ? picker.theme.colors.primary_container : picker.theme.colors.surface_container
                        Text {
                            id: label
                            anchors.centerIn: parent
                            text: parent.modelData
                            color: picker.theme.colors.on_surface
                            font.pixelSize: 14
                        }
                        MouseArea {
                            anchors.fill: parent
                            onClicked: {
                                folders.folder = tool.index === 0 ? picker.homeUrl() : folders.parentFolder
                                picker.selectedIndex = -1
                                picker.toolbarIndex = tool.index
                            }
                        }
                    }
                }
            }
            Text {
                width: parent.width
                text: decodeURIComponent(folders.folder.toString().replace("file://", ""))
                elide: Text.ElideMiddle
                color: picker.theme.colors.on_surface_variant
                font.pixelSize: 14
            }
            GridView {
                id: grid
                width: parent.width
                height: Math.max(1, card.height-156)
                clip: true
                property int columns: Math.max(1, Math.floor(width/128))
                cellWidth: width/columns
                cellHeight: 116
                model: folders
                boundsBehavior: Flickable.StopAtBounds
                delegate: Item {
                    id: tile
                    required property int index
                    width: grid.cellWidth
                    height: grid.cellHeight
                    Rectangle {
                        anchors.fill: parent
                        anchors.margins: 4
                        radius: 12
                        color: picker.theme.colors.surface_container
                        border.width: picker.toolbarIndex === 2 && picker.selectedIndex === tile.index ? 2 : 0
                        border.color: picker.theme.colors.primary
                        Image {
                            id: preview
                            x: 6; y: 6; width: parent.width-12; height: parent.height-34
                            visible: !folders.isFolder(tile.index)
                            source: visible && picker.visible ? folders.get(tile.index, "fileUrl") : ""
                            asynchronous: true
                            sourceSize.width: 160; sourceSize.height: 100
                            fillMode: Image.PreserveAspectFit
                            cache: false
                        }
                        Text {
                            anchors.centerIn: preview
                            visible: folders.isFolder(tile.index)
                            text: "▰"
                            font.pixelSize: 32
                            color: picker.theme.colors.primary
                        }
                        Text {
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.bottom: parent.bottom
                            anchors.margins: 6
                            text: folders.get(tile.index, "fileName") || ""
                            elide: Text.ElideRight
                            font.pixelSize: 12
                            color: picker.theme.colors.on_surface
                        }
                        MouseArea {
                            anchors.fill: parent
                            onClicked: {
                                picker.toolbarIndex = 2
                                picker.selectedIndex = tile.index
                                picker.enterFolder(tile.index)
                            }
                        }
                    }
                }
            }
        }
    }
}
