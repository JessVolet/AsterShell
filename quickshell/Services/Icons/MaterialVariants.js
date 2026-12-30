.pragma library
.import "Packs/MaterialRound.js" as Round
.import "Packs/MaterialFilled.js" as Filled
.import "Packs/MaterialOutlined.js" as Outlined
.import "Packs/MaterialSharp.js" as Sharp
.import "IconRegistry.js" as Registry

function resolve(name, style) {
    const canonical = Registry.canonicalName(name)
    if (style === "filled" && Registry.has(Filled.paths, canonical)) return Filled.paths[canonical]
    if (style === "outlined" && Registry.has(Outlined.paths, canonical)) return Outlined.paths[canonical]
    if (style === "sharp" && Registry.has(Sharp.paths, canonical)) return Sharp.paths[canonical]
    if (Registry.has(Round.paths, canonical)) return Round.paths[canonical]
    return Registry.resolve(name, "material")
}
