import QtQuick
import Quickshell.Services.Pam

// Own the PAM conversation separately from the lock surface.
QtObject {
    id: root
    property string prompt: "Contraseña"
    property string feedback: ""
    property bool authenticated: false
    readonly property bool busy: pam.active
    // Production uses the system login policy. Tests can supply a private policy.
    property string configDirectory: "/etc/pam.d"
    property string pending: ""
    signal succeeded()

    function submit(response) {
        if (authenticated || !response.length) return
        if (pam.active) {
            if (pam.responseRequired) pam.respond(response)
        } else {
            pending = response
            if (!pam.start()) {
                pending = ""
                feedback = "No se pudo iniciar PAM."
            }
        }
    }

    property PamContext pamContext: PamContext {
        id: pam
        config: "login"
        configDirectory: root.configDirectory
        onPamMessage: {
            if (responseRequired) {
                root.prompt = message || "Contraseña"
                if (root.pending.length) {
                    const response = root.pending
                    root.pending = ""
                    respond(response)
                }
            } else if (messageIsError) root.feedback = message
        }
        onCompleted: function(result) {
            root.pending = ""
            root.prompt = "Contraseña"
            if (result === PamResult.Success) {
                root.authenticated = true
                root.succeeded()
            } else root.feedback = "No se pudo autenticar. Inténtalo de nuevo."
        }
    }
}
