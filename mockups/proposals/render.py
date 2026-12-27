"""Render three static layout proposals. Requires rsvg-convert."""
from pathlib import Path
import subprocess

HERE = Path(__file__).resolve().parent
W, H = 1280, 720
BG = "#281b18"
CANVAS = "#211714"
TILE = "#33221e"
HERO = "#733124"
ACCENT = "#ffae9b"
INK = "#f8e2dc"
MUTED = "#cdb1a9"
LINE = "#62423a"

icons = {
    "home": '<rect x="3" y="3" width="7" height="7" rx="2"/><rect x="14" y="3" width="7" height="7" rx="2"/><rect x="3" y="14" width="7" height="7" rx="2"/><rect x="14" y="14" width="7" height="7" rx="2"/>',
    "library": '<path d="M7 7h10c4 0 6 10 4 12-2 2-5-3-7-3h-4c-2 0-5 5-7 3C1 17 3 7 7 7Z"/><path d="M7 10v5m-2.5-2.5h5m6-1h.1m3 2h.1"/>',
    "clock": '<circle cx="12" cy="12" r="9"/><path d="M12 6v6l4 3"/>',
    "settings": '<circle cx="12" cy="12" r="8"/><circle cx="12" cy="12" r="3"/>',
    "battery": '<rect x="2" y="6" width="17" height="12" rx="3"/><path d="M22 10v4M6 9v6m4-6v6m4-6v6"/>',
    "recent": '<path d="M3 10a9 9 0 1 1 2 8M3 4v6h6m3-4v6l4 3"/>',
    "network": '<path d="M2 8q10-9 20 0M5 12q7-6 14 0m-11 4q4-4 8 0"/><circle cx="12" cy="20" r="1"/>',
    "audio": '<path d="M3 9h4l5-4v14l-5-4H3Zm13-1q4 4 0 8m3-11q7 7 0 14"/>',
    "notes": '<rect x="5" y="2" width="14" height="20" rx="3"/><path d="M8 8h8m-8 4h8m-8 4h5"/>',
    "edit": '<path d="m4 16 12-12 4 4L8 20H4Zm10-10 4 4"/>',
}
def rect(x,y,w,h,r,fill,stroke="none",sw=1):
    return f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{r}" fill="{fill}" stroke="{stroke}" stroke-width="{sw}"/>'
def txt(x,y,s,size=18,color=INK,weight=400):
    return f'<text x="{x}" y="{y}" font-size="{size}" font-weight="{weight}" fill="{color}">{s}</text>'
def icon(name,x,y,size=24,color=INK):
    return f'<g transform="translate({x} {y}) scale({size/24})" fill="none" stroke="{color}" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round">{icons[name]}</g>'

# A continuous silhouette rises into the status tab.
outline = 'M52 74 H982 Q1016 74 1016 40 Q1016 14 1044 14 H1240 Q1268 14 1268 42 V668 Q1268 706 1230 706 H50 Q12 706 12 668 V114 Q12 74 52 74 Z'
def draw(kind):
    out = ['<svg xmlns="http://www.w3.org/2000/svg" width="1280" height="720" viewBox="0 0 1280 720"><g font-family="DejaVu Sans, sans-serif">']
    out.append(rect(0,0,W,H,0, "#493029" if kind == "A" else CANVAS))
    if kind == "A":
        out.append(f'<path d="{outline}" fill="{CANVAS}"/>')
    elif kind == "B":
        out.append(f'<path d="{outline}" fill="{CANVAS}" stroke="{LINE}" stroke-width="2"/>')
    else:
        out.append(f'<path d="M36 78 H984 Q1008 78 1020 91 Q1030 101 1050 101 H1244" fill="none" stroke="{LINE}" stroke-width="2"/>')
    out += [rect(36,24,42,42,13,ACCENT), '<path d="M46 54 57 34 68 54Z" fill="none" stroke="#42211a" stroke-width="2.5" stroke-linejoin="round"/>',
            txt(90,42,"ASTER",23,INK,700),txt(91,59,"SHELL",11,MUTED,600)]
    # Navigation has no surrounding capsule.
    for i, name in enumerate(("home","library","recent","notes","settings")):
        x = 410+i*54
        if i == 0:
            out.append(rect(x,19,46,46,23,"#573128"))
            out.append(rect(x+15,64,16,3,1.5,ACCENT))
        out.append(icon(name,x+12,30,22,ACCENT if i == 0 else MUTED))
    out += [icon("battery",1062,32,25,ACCENT),txt(1096,51,"61%",18,INK,500),
            '<path d="M1144 29v24" stroke="#80584d"/>',txt(1158,51,"14:42",20,INK,600)]
    out += [txt(36,119,"Inicio",32,INK,700),txt(156,117,"Tu espacio de juego",17,MUTED),
            rect(1034,99,210,43,22,TILE,LINE),icon("edit",1051,109,22,ACCENT),txt(1082,126,"Editar inicio",16,INK,600)]
    out.append(rect(36,150,596,322,30,HERO))
    out += [icon("library",63,174,36,INK),txt(63,265,"Biblioteca",40,INK,600),
            rect(65,281,48,4,2,ACCENT),txt(65,321,"Tus juegos y aplicaciones",18,INK),
            rect(63,405,180,42,21,ACCENT),txt(82,432,"Abrir biblioteca",16,"#401b14",700)]
    out.append('<g transform="translate(344 186) scale(.83)"><path d="M12 279 102 204 320 190 330 270 186 294Z" fill="#432016"/><path d="M12 279 68 222 232 175 330 203 184 281Z" fill="#ad503b"/><path d="M68 222 98 151 330 110 232 175Z" fill="#542417"/><path d="M98 151 330 110 227 190 68 222Z" fill="#bd6048"/><path d="M98 151 70 62 330 14 245 105Z" fill="#713321"/><path d="M98 151 175 65 285 0 330 0 330 110Z" fill="#df795e"/></g>')
    tiles = [
        (646,150,294,154,"clock","14:42","sáb 26 dic"),
        (950,150,294,154,"settings","Ajustes","Preferencias de la shell"),
        (646,316,294,156,"battery","Energía","61% de carga"),
        (950,316,294,156,"recent","Recientes","Actividad reciente"),
        (36,484,294,156,"network","Conexiones","Red y Bluetooth"),
        (342,484,290,156,"audio","Audio","Salida de sonido"),
        (646,484,294,156,"notes","Notas","Notas rápidas"),
        (950,484,294,156,"home","Diseño","Tema y cuadrícula"),
    ]
    for x,y,w,h,ic,label,sub in tiles:
        out.append(rect(x,y,w,h,26,TILE))
        out.append(rect(x+18,y+15,40,40,15,"#54352c"))
        out.append(icon(ic,x+26,y+23,24,ACCENT))
        out += [txt(x+20,y+87,label,24,INK,600),txt(x+20,y+117,sub,16,MUTED)]
        if ic == "battery":
            out += [rect(x+20,y+h-15,w-40,4,2,LINE),rect(x+20,y+h-15,(w-40)*.61,4,2,ACCENT)]
    out += ['<path d="M36 654H1244" stroke="#543a32"/>',
            txt(36,679,"← ↑ ↓ →    Navegar      Enter    Abrir      E    Editar",15,MUTED),
            txt(1086,679,"ASTER  /  HOME  01",13,MUTED),'</g></svg>']
    svg = HERE / f"{kind}.svg"
    svg.write_text("".join(out), encoding="utf-8")
    subprocess.run(["rsvg-convert", str(svg), "-o", str(HERE / f"{kind}.png")], check=True)

if __name__ == "__main__":
    for option in "ABC":
        draw(option)
