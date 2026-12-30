pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import "HapticProfiles.js" as Profiles

// Dconsole owns the physical controller. No second process opens its device.
QtObject {
    id: haptic
    required property var backend
    property bool enabled: false
    property bool foreground: false
    property int intensity: 60
    property double lastPulse: 0
    property string pendingId: ""
    property bool unsupported: false
    readonly property bool available: backend.connected && !unsupported &&
        (!backend.isolated || Quickshell.env("ASTER_NIRI_GRAB_GAMEPAD") === "1")
    function pulse(kind) {
        if (!enabled || !foreground || !available || pendingId) return
        const now=Date.now()
        if (now-lastPulse < (kind === "confirm" ? 70 : 140)) return
        const values=Profiles.profile(kind,intensity)
        if (!values) return
        pendingId=backend.request("rumble",values)
        if (pendingId) lastPulse=now
    }
    property Connections connection: Connections {
        target: haptic.backend
        function onResponseReceived(id,action,data,error) {
            if (id !== haptic.pendingId || action !== "rumble") return
            haptic.pendingId=""
            if (error) haptic.unsupported=true
        }
        function onConnectedChanged() { haptic.pendingId=""; haptic.unsupported=false }
    }
    // A lost response must never permanently suppress feedback.
    property Timer timeout: Timer {
        interval: 1000
        running: !!haptic.pendingId
        onTriggered: haptic.pendingId=""
    }
}
