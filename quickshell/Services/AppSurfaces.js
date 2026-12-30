// Card types exposed in appearance settings. parentType supplies the app default.
function builtins() {
    return [
        {type:"launcher-tile", label:"Aplicaciones · Tarjeta", parentType:"launcher"},
        {type:"settings-row", label:"Configuración · Fila de ajuste", parentType:"system-center"},
        {type:"settings-nav", label:"Configuración · Navegación", parentType:"system-center", defaultTone:"surface"},
        {type:"settings-content", label:"Configuración · Contenido", parentType:"system-center", defaultTone:"surface"},
        {type:"clock-time", label:"Reloj · Hora"},
        {type:"clock-stopwatch", label:"Reloj · Cronómetro"},
        {type:"clock-alarms", label:"Reloj · Panel de alarmas"},
        {type:"clock-alarm", label:"Reloj · Alarma"},
        {type:"clock-editor", label:"Reloj · Editor"},
        {type:"software-panel", label:"Tienda · Fondo"},
        {type:"software-rail", label:"Tienda · Navegación"},
        {type:"software-shelf", label:"Tienda · Sección"},
        {type:"software-tile", label:"Tienda · Aplicación"},
        {type:"software-header", label:"Tienda · Cabecera"},
        {type:"software-gallery", label:"Tienda · Capturas"},
        {type:"software-description", label:"Tienda · Descripción"},
        {type:"software-origin", label:"Tienda · Origen"},
        {type:"software-activity", label:"Tienda · Actividad"}
    ].map(function(item) {
        return Object.assign({}, item, {parentType: item.parentType ||
            (item.type.indexOf("clock-") === 0 ? "clock" : "software")});
    });
}
if (typeof module !== "undefined") module.exports = {builtins};
