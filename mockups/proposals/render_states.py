"""Static studies of the three V-Shell contexts. Requires rsvg-convert."""
from render import rect, txt, icon, icons, INK, MUTED, ACCENT, TILE, HERO, LINE
from render_island import start, end, brand, artwork, status, control, game_scene, SURFACE

icons.update({
    "trophy": '<path d="M7 3h10v7a5 5 0 0 1-10 0Zm0 2H3v3a4 4 0 0 0 4 4m10-7h4v3a4 4 0 0 1-4 4m-5 3v5m-4 1h8"/>',
    "camera": '<path d="M3 7h5l2-3h4l2 3h5v13H3Z"/><circle cx="12" cy="13" r="4"/>',
    "exit": '<path d="M10 4H4v16h6m-1-8h12m-5-5 5 5-5 5"/>',
    "sliders": '<path d="M4 7h16M4 17h16"/><circle cx="9" cy="7" r="2" fill="#54352c"/><circle cx="15" cy="17" r="2" fill="#54352c"/>',
})

def home_grid(out):
    out += [txt(40,123,"Inicio",32,INK,700),txt(160,121,"Tu espacio de juego",17,MUTED),
            rect(36,148,596,322,30,HERO),icon("library",63,172,36,INK),
            txt(63,263,"Biblioteca",40,INK,600),rect(65,279,48,4,2,ACCENT),
            txt(65,319,"Tus juegos y aplicaciones",18,INK),
            rect(63,403,180,42,21,ACCENT),txt(82,430,"Abrir biblioteca",16,"#401b14",700)]
    artwork(out,344,179)
    tiles=[(646,148,294,154,"clock","14:42","sáb 26 dic"),
           (950,148,294,154,"settings","Ajustes","Preferencias de la shell"),
           (646,314,294,156,"battery","Energía","61% de carga"),
           (950,314,294,156,"recent","Recientes","Actividad reciente"),
           (36,482,294,154,"network","Conexiones","Red y Bluetooth"),
           (342,482,290,154,"audio","Audio","Salida de sonido"),
           (646,482,294,154,"notes","Notas","Notas rápidas"),
           (950,482,294,154,"home","Diseño","Tema y cuadrícula")]
    for x,y,w,h,ic,label,sub in tiles:
        out += [rect(x,y,w,h,26,TILE),rect(x+18,y+15,40,40,15,"#54352c"),
                icon(ic,x+26,y+23,24,ACCENT),txt(x+20,y+87,label,24,INK,600),txt(x+20,y+117,sub,16,MUTED)]
        if ic=="battery":
            out += [rect(x+20,y+h-15,w-40,4,2,LINE),rect(x+20,y+h-15,(w-40)*.61,4,2,ACCENT)]
    out += [f'<path d="M36 650H1244" stroke="{LINE}"/>',
            txt(36,679,"← ↑ ↓ →    Navegar      Enter    Abrir",15,MUTED),
            rect(774,656,222,40,20,TILE,LINE),icon("edit",792,665,21,ACCENT),
            txt(823,682,"Editar diseño",16,INK,600),txt(1090,679,"V-SHELL  /  HOME",13,MUTED)]

def home(expanded=False):
    out=start()
    out += [rect(0,0,1280,720,0,"url(#wall)"),
            '<path d="M0 45C230 -30 430 90 660 27S1050 -18 1280 28V65C1030 9 840 94 630 63S230 13 0 81Z" fill="#ac6554" opacity=".38"/>',
            '<path d="M48 76H984Q1008 76 1008 52V40Q1008 12 1036 12H1240Q1268 12 1268 40V668Q1268 708 1228 708H52Q12 708 12 668V116Q12 76 48 76Z" fill="#211714" stroke="#765044" stroke-width="1.5"/>']
    brand(out)
    out += [icon("battery",1040,31,24,ACCENT),txt(1072,50,"61%",18,INK,500),
            f'<path d="M1126 30v23" stroke="{LINE}"/>',txt(1140,50,"14:42",20,INK,600),
            icon("bell",1212,31,22,ACCENT),'<circle cx="1234" cy="31" r="4" fill="#ffae9b"/>']
    home_grid(out)
    if expanded:
        out += ['<path d="M718 76Q750 76 750 108V482Q750 516 784 516H1244Q1268 516 1268 540V76Z" fill="#2a1d19"/>',
                '<path d="M718 76Q750 76 750 108V482Q750 516 784 516H1244Q1268 516 1268 540" stroke="#765044" stroke-width="1.5" fill="none"/>']
        control(out)
    end(out,"F-sistema-expandido" if expanded else "F-sistema")

def game():
    out=start();game_scene(out)
    end(out,"F-juego")

def overlay():
    out=start();game_scene(out)
    # The game remains visible inside a single overlay frame.
    out += ['<path d="M12 80H1268V708H12Z" fill="#151216" opacity=".34"/>',
            '<path d="M6 6H1274V714H6Z" fill="none" stroke="#2a1d19" stroke-width="12"/>',
            rect(12,12,1256,70,22,"#2a1d19"),
            rect(30,22,50,50,15,"#754135"),icon("library",40,32,30,ACCENT),
            txt(94,42,"Valle del Ocaso",22,INK,700),txt(94,64,"Tiempo jugado  ·  2 h 18 min",15,MUTED),
            icon("battery",1040,31,24,ACCENT),txt(1072,50,"61%",18,INK,500),
            f'<path d="M1126 30v23" stroke="{LINE}"/>',txt(1140,50,"14:42",20,INK,600),
            icon("bell",1212,31,22,ACCENT),'<circle cx="1234" cy="31" r="4" fill="#ffae9b"/>',
            rect(12,562,1256,146,24,"#2a1d19"),
            txt(34,591,"Menú rápido",19,INK,700)]
    actions=[("sliders","Opciones","Ajustes del juego"),("camera","Captura","Guardar imagen"),
             ("trophy","Logros","Ver progreso"),("exit","Salir del juego","Volver a V-Shell")]
    for i,(ic,label,sub) in enumerate(actions):
        x=34+i*306
        out += [rect(x,606,288,78,20,TILE),rect(x+12,621,46,46,16,"#54352c"),
                icon(ic,x+22,631,26,ACCENT),txt(x+70,637,label,18,INK,600),txt(x+70,659,sub,14,MUTED)]
    end(out,"F-overlay")

if __name__=="__main__":
    home();home(True);game();overlay()
