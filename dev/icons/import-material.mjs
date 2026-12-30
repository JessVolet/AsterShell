// Generate the bundled monochrome packs and the searchable icon reference.
// Usage: node dev/icons/import-material.mjs /path/to/@material-design-icons/svg
import fs from "node:fs"
import path from "node:path"
import { fileURLToPath } from "node:url"
import { categories } from "./categories.mjs"

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../..")
const source = path.resolve(process.argv[2] || "/home/vsynlo/Games/node_modules/@material-design-icons/svg")
const read = p => fs.readFileSync(p, "utf8")
const write = (p, data) => {
    const file = path.join(root, p)
    fs.mkdirSync(path.dirname(file), {recursive:true})
    fs.writeFileSync(file, data)
}
const pkg = JSON.parse(read(path.join(source, "package.json")))
if (pkg.name !== "@material-design-icons/svg" || pkg.license !== "Apache-2.0")
    throw Error("Unexpected package or license")
const roles = JSON.parse(read(path.join(root, "dev/icons/roles.json")))
const names = fs.readdirSync(path.join(source, "round")).filter(f => f.endsWith(".svg")).map(f => f.slice(0,-4)).sort()
const nameSet = new Set(names)
const missing = Object.entries(roles).flatMap(([group, values]) =>
    Object.entries(values).filter(([,name]) => !nameSet.has(name)).map(([role,name]) => group+"."+role+" -> "+name))
if (missing.length) throw Error("Unknown roles: " + missing.join(", "))
const attrs = text => Object.fromEntries([...text.matchAll(/([\w:-]+)="([^"]*)"/g)].map(m => [m[1],m[2]]))
function ellipse(cx, cy, rx, ry) {
    return `M${cx-rx} ${cy}a${rx} ${ry} 0 1 0 ${2*rx} 0a${rx} ${ry} 0 1 0 ${-2*rx} 0z`
}
function parse(svg, name) {
    const result = []
    for (const match of svg.matchAll(/<([a-zA-Z][\w:-]*)([^>]*?)\/?\s*>/g)) {
        const tag = match[1], a = attrs(match[2])
        if (tag === "svg" || tag === "g") continue
        if (tag === "path") result.push({d:a.d, odd:a["fill-rule"] === "evenodd"})
        else if (tag === "circle") result.push({d:ellipse(+a.cx,+a.cy,+a.r,+a.r), odd:false})
        else if (tag === "ellipse") result.push({d:ellipse(+a.cx,+a.cy,+a.rx,+a.ry), odd:false})
        else throw Error("Unsupported SVG element "+tag+" in "+name)
    }
    if (!result.length || result.some(p => !p.d || /NaN|undefined/.test(p.d))) throw Error("Invalid path in "+name)
    return result
}
const packs = {}
for (const style of ["round","filled","outlined","sharp"]) {
    const icons = {}
    for (const name of names) icons[name] = parse(read(path.join(source, style, name+".svg")), style+"/"+name)
    packs[style] = icons
    const title = style[0].toUpperCase()+style.slice(1)
    write("quickshell/Services/Icons/Packs/Material"+title+".js",
        ".pragma library\n// Generated from @material-design-icons/svg "+pkg.version+" (Apache-2.0).\nvar paths = "+JSON.stringify(icons)+"\n")
}
const aliases = {}
for (const [group, values] of Object.entries(roles))
    for (const [role, name] of Object.entries(values)) aliases[group+"."+role] = name
write("quickshell/Services/Icons/MaterialRoles.js",
    ".pragma library\n// Generated from dev/icons/roles.json.\nvar roles = "+JSON.stringify(aliases, null, 2)+"\n")
const catalog = names.map(name => ({
    name, category:(categories.find(([,pattern]) => pattern.test(name)) || ["general"])[0],
    roles:Object.keys(aliases).filter(role => aliases[role] === name)
}))
write("docs/icons/material-catalog.json", JSON.stringify({package:pkg.name,version:pkg.version,
    license:pkg.license, runtimeStyles:["round","filled","outlined","sharp"], sourceStyles:["round","filled","outlined","sharp","two-tone"], icons:catalog}, null, 2)+"\n")
const grouped = {}
for (const icon of catalog) (grouped[icon.category] ||= []).push(icon)
let markdown = "# Catálogo Material\n\nGenerado desde `@material-design-icons/svg` "+pkg.version+". Los nombres son identificadores del paquete.\n\n"
markdown += "Ver [galería visual](material-gallery.html), [índice JSON](material-catalog.json) y [contrato de uso](README.md).\n\n"
for (const group of Object.keys(grouped).sort()) {
    markdown += "## "+group+" · "+grouped[group].length+"\n\n"
    markdown += grouped[group].map(i => "`"+i.name+"`"+(i.roles.length ? " ("+i.roles.join(", ")+")" : "")).join(" · ")+"\n\n"
}
write("docs/icons/material-catalog.md", markdown)
const preview = catalog.map(i => ({...i, paths:packs.round[i.name]}))
const json = JSON.stringify(preview).replace(/</g, "\\u003c")
write("docs/icons/material-gallery.html", `<!doctype html>
<html lang="es"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>Galería Material · AsterShell</title>
<style>
*{box-sizing:border-box}body{margin:0;background:#151218;color:#f3e8ef;font:15px system-ui,sans-serif}
header{position:sticky;top:0;background:#211b24;padding:18px 24px;z-index:1;border-bottom:1px solid #483b49}
h1{font-size:24px;margin:0 0 12px}input,select,button{font:inherit;color:inherit;background:#332a35;border:1px solid #655566;border-radius:9px;padding:9px}
input{min-width:240px}main{padding:20px 24px}.grid{display:grid;grid-template-columns:repeat(auto-fill,minmax(155px,1fr));gap:8px}
article{background:#28212b;border-radius:12px;min-width:0;padding:14px;display:flex;flex-direction:column;gap:7px}
svg{width:34px;height:34px;fill:currentColor}code{overflow-wrap:anywhere;color:#ffc0d2}small{color:#bdb0bf;overflow-wrap:anywhere}
button{cursor:pointer}footer{display:flex;gap:12px;align-items:center;margin:18px 0}
</style>
<header><h1>Galería Material · AsterShell</h1>
<input id="search" placeholder="Buscar nombre o uso, p. ej. battery o control">
<select id="category"><option value="">Todas las categorías</option></select>
<span id="count"></span></header><main><div class="grid" id="grid"></div>
<footer><button id="prev">Anterior</button><span id="page"></span><button id="next">Siguiente</button></footer>
<small>Material Rounded · Apache 2.0 · Selecciona un nombre para copiarlo.</small></main>
<script>
const icons = ${json};
const el = id => document.getElementById(id), size = 96;
let page = 0, filtered = icons;
for(const group of [...new Set(icons.map(i=>i.category))].sort()) {
 const option = document.createElement("option"); option.value=option.textContent=group; el("category").append(option);
}
function render(reset=false) {
 if(reset) page=0;
 const query=el("search").value.toLowerCase().trim(), group=el("category").value;
 filtered=icons.filter(i=>(!group||i.category===group)&&(!query||[i.name,...i.roles].join(" ").toLowerCase().includes(query)));
 page=Math.max(0,Math.min(page,Math.ceil(filtered.length/size)-1));
 el("grid").replaceChildren();
 for(const icon of filtered.slice(page*size,(page+1)*size)){
  const card=document.createElement("article"), svg=document.createElementNS("http://www.w3.org/2000/svg","svg");
  svg.setAttribute("viewBox","0 0 24 24");
  for(const p of icon.paths){const shape=document.createElementNS(svg.namespaceURI,"path");shape.setAttribute("d",p.d);shape.setAttribute("fill-rule",p.odd?"evenodd":"nonzero");svg.append(shape)}
  const name=document.createElement("button"); name.textContent=icon.name; name.onclick=()=>navigator.clipboard?.writeText(icon.name);
  const info=document.createElement("small");info.textContent=icon.category+(icon.roles.length?" · "+icon.roles.join(", "):"");
  card.append(svg,name,info);el("grid").append(card);
 }
 el("count").textContent=filtered.length+" iconos";el("page").textContent=(page+1)+" / "+Math.max(1,Math.ceil(filtered.length/size));
 el("prev").disabled=page===0;el("next").disabled=(page+1)*size>=filtered.length;
}
el("search").oninput=()=>render(true);el("category").onchange=()=>render(true);
el("prev").onclick=()=>{page--;render()};el("next").onclick=()=>{page++;render()};render();
</script></html>\n`)
console.log(`${names.length} nombres, 4 estilos de ejecución, ${Object.keys(aliases).length} usos semánticos.`)
console.log(Object.entries(grouped).map(([k,v])=>k+": "+v.length).join(" · "))
