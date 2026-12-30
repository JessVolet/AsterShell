// Palette defaults and user-selectable seed colors. Matugen supplies active roles.
var black = "#000000";
var defaultSeed = "#1745ff";
var presets = [
    {label:"Rojo", seed:"#c43c47"},
    {label:"Naranja", seed:"#bf5700"},
    {label:"Ámbar", seed:"#a66a00"},
    {label:"Lima", seed:"#617d16"},
    {label:"Verde", seed:"#00876b"},
    {label:"Turquesa", seed:"#007e87"},
    {label:"Azul", seed:defaultSeed},
    {label:"Índigo", seed:"#4848b9"},
    {label:"Violeta", seed:"#7744bd"},
    {label:"Magenta", seed:"#a936a5"},
    {label:"Rosa", seed:"#c43773"},
    {label:"Coral", seed:"#c34c35"}
];
function fallback() {
    return {
        background:"#fbf8ff", surface:"#fbf8ff", surface_dim:"#dad9e1",
        surface_bright:"#fbf8ff", surface_container_lowest:"#ffffff",
        surface_variant:"#e1e2ec", surface_tint:"#1042ff",
        secondary:"#535e92", on_secondary:"#ffffff",
        tertiary:"#745471", on_tertiary:"#ffffff",
        error:"#ba1a1a", on_error:"#ffffff",
        error_container:"#ffdad6", on_error_container:"#410002", surface_container:"#efedf7", surface_container_low:"#f5f2fb",
        surface_container_high:"#e9e6f0", surface_container_highest:"#e2e1ef",
        on_surface:"#191b24", on_surface_variant:"#444653", primary:"#1042ff", on_primary:"#ffffff",
        primary_container:"#dce1ff", on_primary_container:"#001358",
        secondary_container:"#e1e2f5", on_secondary_container:"#171b2c",
        tertiary_container:"#f2d9f5", on_tertiary_container:"#2e122f",
        inverse_surface:"#303038", inverse_on_surface:"#f2eff7", inverse_primary:"#b7c4ff", scrim:"#000000",
        outline:"#747684", outline_variant:"#c5c6d4"
    };
}
function amoled(base) {
    return Object.assign({},base,{
        background:"#000000", surface:"#000000", surface_dim:"#000000", surface_bright:"#202027",
        surface_container_lowest:"#000000", surface_container_low:"#0c0c12",
        surface_container:"#101016", surface_container_high:"#191921", surface_container_highest:"#24242e"
    });
}
