import QtQuick

// Optional DCommon backends. Paths retains its native Quickshell fallback.
QtObject {
    id: integration
    property QtObject i18n: QtObject {
        readonly property bool isRtl: false
        readonly property var messages: ({
            "Reset to default": "Restaurar valor predeterminado",
            "Close": "Cerrar", "Minimize": "Minimizar", "Maximize": "Maximizar",
            "Restore": "Restaurar", "Decrease": "Disminuir", "Increase": "Aumentar",
            "Search settings": "Buscar ajustes", "No matches": "Sin resultados"
        })
        function tr(term, context, isRealContext) {
            return messages[term] || term
        }
    }
    property QtObject log: QtObject {
        function scoped(module) {
            const prefix = "[DCommon/" + module + "]"
            return {
                debug: function(message) { console.debug(prefix, message) },
                info: function(message) { console.info(prefix, message) },
                warn: function(message) { console.warn(prefix, message) },
                error: function(message) { console.error(prefix, message) },
                fatal: function(message) { console.error(prefix, message) }
            }
        }
    }
}
