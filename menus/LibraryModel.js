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
            if (result.length>=limit) break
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
        iconSize:clamp(Number(value("iconSize")) || 42,32,112),
        iconFit:value("iconFit") === "cover" ? "cover" : "contain",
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
function rows(games, offset, width, height, settingsFor) {
    let total=0
    const items=games.map(g => {
        const size=Math.max(20,Math.min(settingsFor(g).iconSize,Math.max(20,width*0.34)))
        const h=Math.max(62,size+20)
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
