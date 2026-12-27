// Dock entries describe destinations. The host owns activation.
function defaults() {
    return [
        {label: "Biblioteca", icon: "library", action: "library", desktopId: ""},
        {label: "Multimedia", icon: "play", action: "media", desktopId: ""},
        {label: "Audio", icon: "audio", action: "audio", desktopId: ""},
        {label: "Ajustes", icon: "settings", action: "settings", desktopId: ""}
    ]
}

function normalize(entries) {
    if (!Array.isArray(entries)) return []
    return entries.reduce(function(result, entry) {
        if (!entry || typeof entry !== "object") return result
        const label = typeof entry.label === "string" ? entry.label.trim() : ""
        const desktopId = typeof entry.desktopId === "string" ? entry.desktopId.trim() : ""
        const action = typeof entry.action === "string" ? entry.action.trim() : ""
        // Desktop IDs are passed to the host as identifiers, never shell commands.
        if (!label || (desktopId && !/^[A-Za-z0-9][A-Za-z0-9._-]*$/.test(desktopId))) return result
        if (action && !/^[A-Za-z][A-Za-z0-9]*$/.test(action)) return result
        if (!action && !desktopId) return result
        const icon = typeof entry.icon === "string" && entry.icon.trim() ? entry.icon.trim() : "grid"
        result.push({label: label, icon: icon, action: action || "launch", desktopId: desktopId})
        return result
    }, [])
}

if (typeof module !== "undefined") module.exports = {defaults, normalize}
