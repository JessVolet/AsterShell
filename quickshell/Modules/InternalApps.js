// Trusted, bundled QML applications. Paths are relative to Modules/.
function descriptor(id) {
    const apps = {
        home: {id:"home",kind:"shell",title:"Inicio",icon:"grid",lifecycle:"root"},
        library: {id:"library",kind:"vapp",title:"Biblioteca",icon:"library",lifecycle:"resident"},
        system: {id:"system",kind:"vapp",title:"Configuración",icon:"system.settings",lifecycle:"resident"},
        notes: {id:"notes",kind:"vapp",title:"Notas",icon:"notes",lifecycle:"resident"},
        media: {id:"media",kind:"vapp",title:"Multimedia",icon:"music",lifecycle:"transient"},
        recent: {id:"recent",kind:"vapp",lifecycle:"hosted",title:"Recientes",icon:"recent",source:"SystemCenter/RecentApp.qml"},
        software: {id:"software",kind:"vapp",lifecycle:"hosted",title:"Tienda",icon:"system.apps",source:"Software/SoftwareApp.qml"},
        applications: {id:"applications",kind:"vapp",lifecycle:"hosted",title:"Aplicaciones",icon:"system.apps",source:"Applications/ApplicationsApp.qml"},
        clock: {id:"clock",kind:"vapp",lifecycle:"hosted",title:"Reloj",icon:"clock",source:"Clock/ClockApp.qml"}
    }
    return Object.prototype.hasOwnProperty.call(apps,id) ? apps[id] : null
}
if (typeof module !== "undefined") module.exports = {descriptor}
