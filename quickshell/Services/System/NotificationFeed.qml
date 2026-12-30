import QtQuick
import Quickshell.Services.Notifications
import "NotificationPolicy.js" as Policy

// Load only when this shell is explicitly selected as notification daemon.
Item {
    id: feed
    visible: false
    property bool quiet: false
    property string rulesJson: "{}"
    property var seenApplications: []
    readonly property var rules: Policy.parse(rulesJson)
    // History contains plain values so it survives notification object closure.
    property var entries: []
    readonly property int historyLimit: 100
    signal popupRequested(var entry)

    function remember(notification) {
        const name = String(notification.appName || "").trim()
        if (name) {
            const id = Policy.key(name)
            const names = seenApplications.filter(n => Policy.key(n) !== id)
            names.unshift(name)
            seenApplications = names.slice(0, 200)
        }
        const mode = Policy.mode(rules, name)
        if (mode === "ignore") return false
        const entry = {
            id: notification.id,
            summary: notification.summary || "",
            body: notification.body || "",
            appName: notification.appName || "",
            receivedAt: Date.now()
        }
        const next = entries.filter(item => item.id !== entry.id)
        next.unshift(entry)
        entries = next.slice(0, historyLimit)
        if (!quiet && mode !== "silent") popupRequested(entry)
        return true
    }

    NotificationServer {
        id: server
        keepOnReload: true
        onNotification: function(notification) {
            notification.tracked = true
            if (!feed.remember(notification)) notification.dismiss()
        }
    }

    function dismiss(entry) {
        if (!entry) return
        const live = server.trackedNotifications.values.find(item => item.id === entry.id)
        if (live) live.dismiss()
        entries = entries.filter(item => item.id !== entry.id)
    }

    function clearHistory() {
        const live = server.trackedNotifications.values.slice()
        for (const notification of live) notification.dismiss()
        entries = []
    }
}
