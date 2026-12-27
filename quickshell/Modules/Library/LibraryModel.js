.pragma library

function folders(games) {
    const recent = games.filter(g => Number(g.last_played_at || g.recentOrder || 0) > 0)
        .slice().sort((a,b) => Number(b.last_played_at || b.recentOrder || 0) - Number(a.last_played_at || a.recentOrder || 0)).slice(0,5)
    const favorites = games.filter(g => g.is_favorite || g.favorite)
    const platforms = Array.from(new Set(games.map(g => g.platform || "Sin plataforma"))).sort((a,b) => a.localeCompare(b))
    return [{id:"recent", label:"5 recientes", games:recent}, {id:"favorites", label:"Favoritos", games:favorites}]
        .concat(platforms.map(p => ({id:"platform:" + p, label:/^[a-z0-9]{1,5}$/.test(p) ? p.toUpperCase() : p,
            games:games.filter(g => (g.platform || "Sin plataforma") === p)})))
}
function clamp(n, min, max) { return Math.max(min, Math.min(max, n)) }
// Keys correspond to the bundled RetroArch Dot-art illustrations.
function platformArtKey(platform) {
    const key=String(platform || "").toLowerCase().replace(/[^a-z0-9]/g,"")
    const aliases={
        gba:"gba",gameboyadvance:"gba",gb:"gb",gameboy:"gb",gbc:"gbc",gameboycolor:"gbc",
        nds:"nds",ds:"nds",nintendods:"nds","3ds":"3ds",nintendo3ds:"3ds",
        nes:"nes",famicom:"nes",nintendoentertainmentsystem:"nes",
        snes:"snes",supernintendo:"snes",supernintendoentertainmentsystem:"snes",
        n64:"n64",nintendo64:"n64",gc:"gc",gamecube:"gc",ngc:"gc",wii:"wii",
        ps1:"ps1",psx:"ps1",playstation:"ps1",ps2:"ps2",ps3:"ps3",ps4:"ps4",
        playstation2:"ps2",playstation3:"ps3",playstation4:"ps4",
        psp:"psp",playstationportable:"psp",vita:"vita",psvita:"vita",
        genesis:"genesis",megadrive:"genesis",dreamcast:"dreamcast",saturn:"saturn",xbox:"xbox"
    }
    return Object.prototype.hasOwnProperty.call(aliases,key) ? aliases[key] : ""
}
function time(sec) {
    const minutes = Math.floor(Math.max(0, Number(sec) || 0) / 60)
    return Math.floor(minutes / 60) + " h " + (minutes % 60) + " min"
}
function date(sec) {
    if (!sec) return "Sin sesiones"
    const d = new Date(Number(sec) * 1000)
    return isNaN(d.getTime()) ? "Sin sesiones" : d.toLocaleDateString("es", {day:"numeric", month:"short", year:"numeric"})
}
function asset(path) {
    if (!path) return ""
    const s = String(path)
    return s.startsWith("/") ? "file://" + s.split("/").map(encodeURIComponent).join("/") : s
}
// Prefer the user's artwork overrides, then the catalog's covers.
function coverArt(games, overrides, defaults, limit) {
    const result=[], seen=Object.create(null)
    for (const game of games || []) {
        const custom=assetSettings(overrides,game,defaults).icon
        const url=asset(custom || game.coverUrl || game.cover_url || game.cover_path || game.iconUrl || game.icon_url)
        if (url && !seen[url]) {
            seen[url]=true
            result.push(url)
            if (limit > 0 && result.length>=limit) break
        }
    }
    return result
}
function readAssets(json) {
    try {
        const value=JSON.parse(json || "{}")
        return value && typeof value === "object" && !Array.isArray(value) ? value : {}
    } catch (error) { return {} }
}
function assetSettings(overrides, game, defaults) {
    const raw=game && overrides ? overrides[String(game.id)] || {} : {}
    const base=defaults || {}
    function value(key) { return raw[key] !== undefined ? raw[key] : base[key] }
    function path(key) {
        const v=typeof value(key) === "string" ? value(key) : ""
        return game ? v.replace(/\{id\}/g,String(game.id)) : v
    }
    return {
        icon:path("icon"), banner:path("banner"), bg:path("bg"),
        iconSize:clamp(Number(value("iconSize")) || 72,32,112),
        iconFit:value("iconFit") === "contain" ? "contain" : "cover",
        bannerFit:value("bannerFit") === "contain" ? "contain" : "cover",
        bgFit:value("bgFit") === "contain" ? "contain" : "cover"
    }
}
function assetDifference(settings, inherited) {
    const diff={}
    Object.keys(settings).forEach(key => {
        if (settings[key] !== inherited[key]) diff[key]=settings[key]
    })
    return diff
}
function withoutDisplayOverrides(overrides) {
    const next={}
    Object.keys(overrides || {}).forEach(id => {
        const entry=Object.assign({},overrides[id])
        const displayKeys=["iconSize","iconFit","bannerFit","bgFit"]
        displayKeys.forEach(key => delete entry[key])
        if (Object.keys(entry).length) next[id]=entry
    })
    return next
}
// Row heights follow each game's icon size. Interpolate the scroll position
// between rows so differently sized icons still animate smoothly.
function rowSize(game, width, settings) {
    return Math.max(20, Math.min(settings.iconSize, Math.max(20, width * 0.40)))
}
function rowHeight(size) { return Math.max(62, size + 20) }
function rows(games, offset, width, height, settingsFor) {
    let total=0
    const items=games.map(g => {
        const size=rowSize(g,width,settingsFor(g))
        const h=rowHeight(size)
        const item={y:total,h:h,size:size}
        total+=h
        return item
    })
    const pos=clamp(offset,0,Math.max(0,items.length-1))
    const a=Math.floor(pos), b=Math.min(a+1,items.length-1)
    const center=items.length ? (items[a].y+items[a].h/2)*(1-(pos-a)) +
        (items[b].y+items[b].h/2)*(pos-a) : 0
    return {items:items,scroll:clamp(center-height/2,0,Math.max(0,total-height))}
}
function achievements(data) {
    if (!data) return []
    let a = data.Achievements || data.achievements || []
    return Array.isArray(a) ? a : Object.values(a)
}
function hit(hits, x, y) {
    for (let i = hits.length-1; i >= 0; i--) {
        const h = hits[i]
        if (x >= h.x && y >= h.y && x <= h.x+h.w && y <= h.y+h.h) return h
    }
    return null
}
