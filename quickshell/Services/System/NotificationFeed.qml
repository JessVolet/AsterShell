import QtQuick
import Quickshell.Services.Notifications

// Load only when this shell is explicitly selected as notification daemon.
Item {
    id: feed
    visible: false
    readonly property var entries: server.trackedNotifications.values
    NotificationServer {
        id: server
        keepOnReload: true
        onNotification: function(notification) { notification.tracked = true }
    }
    function dismiss(notification) { if (notification) notification.dismiss() }
}
