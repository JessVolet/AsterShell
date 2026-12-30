pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io

// One output-monitor stream for all visible players. Capture is opt-in.
Item {
    id: pulse
    visible: false
    property bool enabledByUser: false
    property bool foreground: false
    property string sinkKey: ""
    property var consumers: []
    property real rms: 0
    property string state: "idle"
    property bool retryAllowed: true
    readonly property bool wanted: enabledByUser && foreground &&
        consumers.some(function(c) { return c && c.wantsPulse })
    readonly property string executable: Quickshell.env("VSHELL_EXECUTABLE") || ""

    function registerConsumer(c) {
        if (consumers.indexOf(c)<0) consumers=consumers.concat([c])
    }
    function unregisterConsumer(c) {
        consumers=consumers.filter(function(item) { return item && item !== c })
    }
    onWantedChanged: {
        retry.stop()
        restartCapture.stop()
        retryAllowed=true
        rms=0
        state=wanted ? (executable ? "starting" : "unavailable") : "idle"
    }
    onSinkKeyChanged: {
        if (!wanted) return
        retry.stop()
        retryAllowed=false
        rms=0
        state="starting"
        restartCapture.restart()
    }
    Process {
        id: capture
        running: pulse.wanted && pulse.retryAllowed && !!pulse.executable
        command: [pulse.executable,"helper","audio-pulse"]
        stdout: SplitParser {
            onRead: function(data) {
                if (!pulse.wanted) return
                try {
                    const sample=JSON.parse(data)
                    if (sample.state === "active") {
                        pulse.state="active"
                        pulse.rms=Math.max(0,Math.min(1,Number(sample.rms) || 0))
                    } else if (sample.state === "silent" || sample.state === "unavailable") {
                        pulse.state=sample.state
                        pulse.rms=0
                        pulse.retryAllowed=false
                        retry.restart()
                    }
                } catch (error) { console.warn("Aster audio pulse: invalid sample") }
            }
        }
        onExited: {
            if (pulse.wanted && pulse.retryAllowed && !restartCapture.running) {
                if (pulse.state === "active" || pulse.state === "starting") pulse.state="unavailable"
                pulse.rms=0
                pulse.retryAllowed=false
                retry.restart()
            }
        }
    }
    Timer {
        id: retry
        interval: pulse.state === "silent" ? 5000 : 15000
        onTriggered: if (pulse.wanted) { pulse.state="starting"; pulse.retryAllowed=true }
    }
    Timer {
        id: restartCapture
        interval: 150
        onTriggered: if (pulse.wanted) pulse.retryAllowed=true
    }
}
