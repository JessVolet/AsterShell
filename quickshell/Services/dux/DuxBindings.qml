pragma ComponentBehavior: Bound
import QtQuick
import qs.DCommon.Common as DC

// One binding owner for the shared DCommon singletons.
Item {
    id: integration
    visible: false
    required property var theme
    required property var preferences
    readonly property var roleBindings: bridge.roleBindings

    DuxThemeBridge {
        id: bridge
        theme: integration.theme
        preferences: integration.preferences
    }
    DuxIntegration { id: backends }
    Binding { target: DC.I18n; property: "backend"; value: backends.i18n }
    Binding { target: DC.Log; property: "backend"; value: backends.log }
    Binding { target: DC.Style; property: "theme"; value: bridge }
    Binding { target: DC.Style; property: "settings"; value: integration.preferences }
}
