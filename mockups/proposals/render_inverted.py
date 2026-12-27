"""Static studies of a downward status tab. Requires rsvg-convert."""
from pathlib import Path
import subprocess
from render import rect, txt, icon, INK, MUTED, ACCENT, TILE, HERO, LINE

HERE = Path(__file__).resolve().parent
SURFACE = "#231916"

def draw(bottom):
    out = ['''<svg xmlns="http://www.w3.org/2000/svg" width="1280" height="720" viewBox="0 0 1280 720">
    <defs><linearGradient id="wall" x1="0" y1="0" x2="1" y2="1"><stop stop-color="#50353c"/><stop offset=".48" stop-color="#6e3c32"/><stop offset="1" stop-color="#302538"/></linearGradient>
    <linearGradient id="wave" x1="0" y1="0" x2="1" y2="1"><stop stop-color="#b96851" stop-opacity=".8"/><stop offset="1" stop-color="#674059" stop-opacity=".25"/></linearGradient></defs>
    <g font-family="DejaVu Sans, sans-serif">''']
    out += [rect(0,0,1280,720,0,"url(#wall)"),
            '<path d="M0 48C220 -38 340 90 590 31S1000 -32 1280 20V70C1000 18 835 95 590 76S250 20 0 90Z" fill="url(#wave)"/>',
            '<path d="M0 662C260 594 470 740 760 683S1110 620 1280 656V720H0Z" fill="url(#wave)"/>']
    if bottom:
        # One content surface, extending into a downward status tab.
        out.append(f'<path d="M52 82H1228Q1258 82 1258 112V630Q1258 660 1228 660H1090Q1068 660 1068 684Q1068 708 1048 708H790Q770 708 770 684Q770 660 748 660H52Q22 660 22 630V112Q22 82 52 82Z" fill="{SURFACE}"/>')
        brand_y = 20
        status_y = 675
    else:
        # The bar and the content join only at the downward tab.
        out.append(f'<path d="M32 12H1248Q1268 12 1268 32V102Q1268 120 1246 120H1028Q1008 120 1008 102V76Q1008 64 996 64H32Q12 64 12 44V32Q12 12 32 12Z" fill="{SURFACE}"/>')
        out.append(rect(22,94,1236,602,30,SURFACE))
        brand_y = 18
        status_y = 81
    out += [rect(36,brand_y+4,42,42,13,ACCENT),
            '<path d="M46 %s 57 %s 68 %sZ" fill="none" stroke="#42211a" stroke-width="2.5" stroke-linejoin="round"/>' % (brand_y+34,brand_y+14,brand_y+34),
            txt(90,brand_y+22,"ASTER",23,INK,700),txt(91,brand_y+39,"SHELL",11,MUTED,600)]
    for i,name in enumerate(("home","library","recent","notes","settings")):
        x=410+i*54
        if i == 0:
            out.append(rect(x,brand_y+2,46,46,23,"#573128"))
        out.append(icon(name,x+12,brand_y+14,22,ACCENT if i == 0 else MUTED))
    sx = 805 if bottom else 1045
    out += [icon("battery",sx,status_y+4,23,ACCENT),txt(sx+32,status_y+22,"61%",17,INK,500),
            f'<path d="M{sx+81} {status_y+3}v22" stroke="{LINE}"/>',
            txt(sx+96,status_y+22,"14:42",19,INK,600)]
    dy = -8 if bottom else 0
    out += [txt(40,137+dy,"Inicio",30,INK,700),txt(158,135+dy,"Tu espacio de juego",17,MUTED)]
    if bottom:
        out += [rect(1034,111+dy,204,40,20,TILE,LINE),icon("edit",1050,120+dy,21,ACCENT),txt(1080,137+dy,"Editar inicio",16,INK,600)]
    else:
        out += [rect(780,21,190,36,18,TILE,LINE),icon("edit",794,28,20,ACCENT),txt(824,45,"Editar inicio",16,INK,600)]
    y0=160+dy
    row_h=148 if bottom else 154
    gap=12
    hero_h=row_h*2+gap
    y2=y0+hero_h+gap
    out += [rect(36,y0,596,hero_h,28,HERO),icon("library",63,y0+24,35,INK),
            txt(63,y0+109,"Biblioteca",40,INK,600),rect(65,y0+126,48,4,2,ACCENT),
            txt(65,y0+165,"Tus juegos y aplicaciones",18,INK),
            rect(63,y0+hero_h-62,180,42,21,ACCENT),txt(82,y0+hero_h-35,"Abrir biblioteca",16,"#401b14",700)]
    out.append(f'<g transform="translate(344 {y0+20}) scale(.80)"><path d="M12 279 102 204 320 190 330 270 186 294Z" fill="#432016"/><path d="M12 279 68 222 232 175 330 203 184 281Z" fill="#ad503b"/><path d="M68 222 98 151 330 110 232 175Z" fill="#542417"/><path d="M98 151 330 110 227 190 68 222Z" fill="#bd6048"/><path d="M98 151 70 62 330 14 245 105Z" fill="#713321"/><path d="M98 151 175 65 285 0 330 0 330 110Z" fill="#df795e"/></g>')
    tiles=[(646,y0,294,row_h,"clock","14:42","sáb 26 dic"),
           (950,y0,294,row_h,"settings","Ajustes","Preferencias de la shell"),
           (646,y0+row_h+gap,294,row_h,"battery","Energía","61% de carga"),
           (950,y0+row_h+gap,294,row_h,"recent","Recientes","Actividad reciente"),
           (36,y2,294,row_h,"network","Conexiones","Red y Bluetooth"),
           (342,y2,290,row_h,"audio","Audio","Salida de sonido"),
           (646,y2,294,row_h,"notes","Notas","Notas rápidas"),
           (950,y2,294,row_h,"home","Diseño","Tema y cuadrícula")]
    for x,y,w,h,ic,label,sub in tiles:
        out += [rect(x,y,w,h,24,TILE),rect(x+18,y+14,40,40,15,"#54352c"),
                icon(ic,x+26,y+22,24,ACCENT),txt(x+20,y+84,label,24,INK,600),txt(x+20,y+113,sub,16,MUTED)]
        if ic == "battery":
            out += [rect(x+20,y+h-14,w-40,4,2,LINE),rect(x+20,y+h-14,(w-40)*.61,4,2,ACCENT)]
    foot_y=646 if bottom else 670
    out += [f'<path d="M36 {foot_y-20}H1244" stroke="{LINE}"/>',
            txt(36,foot_y,"← ↑ ↓ →    Navegar      Enter    Abrir      E    Editar",15,MUTED),
            txt(1090,foot_y,"ASTER  /  HOME  01",13,MUTED),'</g></svg>']
    name = "D-abajo" if bottom else "D-arriba"
    svg=HERE / (name+".svg")
    svg.write_text("".join(out), encoding="utf-8")
    subprocess.run(["rsvg-convert",str(svg),"-o",str(HERE / (name+".png"))],check=True)

if __name__ == "__main__":
    draw(False)
    draw(True)
