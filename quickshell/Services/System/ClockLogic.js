function pad(n) { return String(n).padStart(2,"0") }
function dateKey(d) { return d.getFullYear()+"-"+pad(d.getMonth()+1)+"-"+pad(d.getDate()) }
function normalizeMinute(n) { return ((Math.round(n)%1440)+1440)%1440 }
const everyDay=127
function daysMask(value) {
    return Number.isInteger(value) && value > 0 && value <= everyDay ? value : everyDay
}
// Monday is bit 0, Sunday is bit 6.
function dayBit(date) { return 1 << ((date.getDay()+6)%7) }
function dayText(mask) {
    const days=["L","M","X","J","V","S","D"]
    const valid=daysMask(mask)
    return valid === everyDay ? "Todos los días" : days.filter((_,i) => valid & (1 << i)).join(" · ")
}
function timeText(minutes) {
    const n=normalizeMinute(minutes)
    return pad(Math.floor(n/60))+":"+pad(n%60)
}
function elapsed(base, started, now) {
    return Math.max(0,base)+(started > 0 ? Math.max(0,now-started) : 0)
}
function stopwatchText(ms) {
    const n=Math.max(0,Math.floor(ms/10))
    return pad(Math.floor(n/6000))+":"+pad(Math.floor(n/100)%60)+"."+pad(n%100)
}
function parse(json) {
    let values
    try { values=JSON.parse(json || "[]") } catch (_) { return [] }
    if (!Array.isArray(values)) return []
    const seen={}
    return values.slice(0,32).filter(a => {
        if (!a || typeof a.id !== "string" || !/^[a-zA-Z0-9-]+$/.test(a.id) ||
                seen[a.id] || !Number.isInteger(a.minute) || a.minute<0 || a.minute>=1440) return false
        seen[a.id]=true
        return true
    }).map(a => ({id:a.id,minute:a.minute,enabled:a.enabled === true,days:daysMask(a.days),lastDate:String(a.lastDate || "")}))
}
function due(alarms, date) {
    const key=dateKey(date), minute=date.getHours()*60+date.getMinutes()
    const fired=[]
    const next=alarms.map(a => {
        if (!a.enabled || !(daysMask(a.days) & dayBit(date)) || a.minute !== minute || a.lastDate === key) return a
        fired.push(a.id)
        return Object.assign({},a,{lastDate:key})
    })
    return {alarms:next,fired}
}
if (typeof module !== "undefined") module.exports={pad,dateKey,normalizeMinute,everyDay,daysMask,dayBit,dayText,timeText,elapsed,stopwatchText,parse,due}
