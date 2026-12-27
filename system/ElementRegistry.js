// Trusted local element types. Sources are relative to the project root.
function builtins() {
    return [
        {type:"library", label:"Biblioteca", source:"elements/IconElement.qml", size:[2,2], action:"library"},
        {type:"settings", label:"Ajustes", source:"elements/IconElement.qml", size:[1,1], action:"settings"},
        {type:"clock", label:"Reloj", source:"elements/ClockElement.qml", size:[1,1], action:"calendar", interval:5},
        {type:"battery", label:"Batería", source:"elements/BatteryElement.qml", size:[1,1], action:"battery", interval:5},
        {type:"recent", label:"Recientes", source:"elements/IconElement.qml", size:[1,1], action:"recent"},
        {type:"connections", label:"Conexiones", source:"elements/IconElement.qml", size:[1,1], action:"connections"},
        {type:"audio", label:"Audio", source:"elements/IconElement.qml", size:[1,1], action:"audio"},
        {type:"notes", label:"Notas", source:"elements/IconElement.qml", size:[1,1], action:"notes"},
        {type:"layout", label:"Diseño", source:"elements/IconElement.qml", size:[1,1], action:"layout"},
        {type:"game", label:"Juego", source:"elements/GameElement.qml", size:[1,1], action:"launchGame"},
        {type:"calendar", label:"Calendario", source:"elements/CalendarElement.qml", size:[2,1], action:"calendar", interval:5},
        {type:"music", label:"Música", source:"elements/MediaElement.qml", size:[2,1], action:"media", interval:5},
        {type:"photos", label:"Fotos", source:"elements/PhotosElement.qml", size:[2,2], action:"photos", interval:5},
        {type:"friends", label:"Amigos", source:"elements/FriendsElement.qml", size:[2,1], action:"friends", interval:5}
    ];
}
function find(catalog, type) {
    for (var i=0; i<catalog.length; i++) if (catalog[i].type === type) return catalog[i];
    return null;
}
if (typeof module !== "undefined") module.exports = {builtins, find};
