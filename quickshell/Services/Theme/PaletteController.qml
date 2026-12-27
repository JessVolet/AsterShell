pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io

Item {
    id: controller
    visible: false
    required property var preferences
    property string pendingMode: ""
    signal generated()

    function apply(mode) {
        if (generator.running) {
            pendingMode = mode
            return
        }
        const script = decodeURIComponent(Qt.resolvedUrl("../../theme/generate.py").toString().replace(/^file:\/\//, ""))
        const source = preferences.useWallpaperColors && preferences.backgroundUrl
            ? ["--image", decodeURIComponent(preferences.backgroundUrl.replace(/^file:\/\//, ""))]
            : ["--color", preferences.themeSeed]
        generator.command = ["python3", script].concat(source, ["--mode", mode, "--output", Quickshell.statePath("palette.json")])
        generator.running = true
    }

    function setTheme(seed, mode) {
        preferences.themeSeed = seed
        preferences.useWallpaperColors = false
        apply(mode)
    }

    function setMode(appearance) {
        preferences.appearance = appearance
        apply(appearance === "light" ? "light" : "dark")
    }

    Process {
        id: generator
        stderr: StdioCollector {
            onStreamFinished: if (text.trim().length) console.warn("Aster: Matugen:", text.trim())
        }
        // qmllint disable signal-handler-parameters
        onExited: function(exitCode) { if (exitCode === 0) controller.generated() }
        // qmllint enable signal-handler-parameters
        onRunningChanged: if (!running && controller.pendingMode !== "") {
            const mode = controller.pendingMode
            controller.pendingMode = ""
            Qt.callLater(function() { controller.apply(mode) })
        }
    }
}
