// Trusted local element types. Sources are relative to the Quickshell root.
function builtins() {
    return [
        {type:"library", label:"Biblioteca", source:"Modules/Home/Elements/IconElement.qml", size:[2,2], action:"library"},
        {type:"software", label:"Centro de software", source:"Modules/Home/Elements/IconElement.qml", size:[1,1], action:"software"},
        {type:"applications", label:"Aplicaciones", source:"Modules/Home/Elements/IconElement.qml", size:[1,1], action:"applications"},
        {type:"application", label:"Aplicación", source:"Modules/Home/Elements/IconElement.qml", size:[1,1], action:"launch"},
        {type:"settings", label:"Ajustes", source:"Modules/Home/Elements/IconElement.qml", size:[1,1], action:"settings"},
        {type:"clock", label:"Reloj", source:"Modules/Home/Elements/ClockElement.qml", size:[1,1], action:"clock", interval:5},
        {type:"battery", label:"Batería", source:"Modules/Home/Elements/BatteryElement.qml", size:[1,1], action:"battery", interval:5},
        {type:"recent", label:"Recientes", source:"Modules/Home/Elements/IconElement.qml", size:[1,1], action:"recent"},
        {type:"connections", label:"Conexiones", source:"Modules/Home/Elements/IconElement.qml", size:[1,1], action:"connections"},
        {type:"audio", label:"Audio", source:"Modules/Home/Elements/IconElement.qml", size:[1,1], action:"audio"},
        {type:"notes", label:"Notas", source:"Modules/Home/Elements/IconElement.qml", size:[1,1], action:"notes"},
        {type:"layout", label:"Diseño", source:"Modules/Home/Elements/IconElement.qml", size:[1,1], action:"layout"},
        {type:"game", label:"Juego", source:"Modules/Home/Elements/GameElement.qml", size:[1,1], action:"launchGame"},
        {type:"calendar", label:"Calendario", source:"Modules/Home/Elements/CalendarElement.qml", size:[2,1], action:"calendar", interval:5},
        {type:"music", label:"Música", source:"Modules/Home/Elements/MediaElement.qml", size:[2,1], action:"media", interval:5},
        {type:"photos", label:"Fotos", source:"Modules/Home/Elements/PhotosElement.qml", size:[2,2], action:"photos", interval:5},
        {type:"friends", label:"Amigos", source:"Modules/Home/Elements/FriendsElement.qml", size:[2,1], action:"friends", interval:5}
    ];
}
function find(catalog, type) {
    for (var i=0; i<catalog.length; i++) if (catalog[i].type === type) return catalog[i];
    return null;
}
if (typeof module !== "undefined") module.exports = {builtins, find};
