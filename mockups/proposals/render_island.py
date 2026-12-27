"""Render static studies of the status island. Requires rsvg-convert."""
from pathlib import Path
import math
import random
import subprocess
from render import rect, txt, icon, icons, INK, MUTED, ACCENT, TILE, HERO, LINE

HERE = Path(__file__).resolve().parent
SURFACE = "#211714"
PANEL = "#2a1d19"
icons.update({
    "bell": '<path d="M5 17h14l-2-3V9a5 5 0 0 0-10 0v5Zm5 3h4"/>',
    "down": '<path d="m6 9 6 6 6-6"/>',
    "volume": '<path d="M3 9h4l5-4v14l-5-4H3Zm13-1q4 4 0 8"/>',
    "moon": '<path d="M19 15A8 8 0 0 1 9 4a8.5 8.5 0 1 0 10 11Z"/>',
    "message": '<path d="M4 4h16v12H9l-5 4Z"/><path d="M8 8h8m-8 4h5"/>',
    "download": '<path d="M12 3v12m-5-5 5 5 5-5M4 17v4h16v-4"/>',
})

def start():
    return ['''<svg xmlns="http://www.w3.org/2000/svg" width="1280" height="720" viewBox="0 0 1280 720">
    <defs>
      <linearGradient id="wall" x1="0" y1="0" x2="1" y2="1"><stop stop-color="#48303a"/><stop offset=".55" stop-color="#704237"/><stop offset="1" stop-color="#392b3c"/></linearGradient>
      <linearGradient id="art" x1="0" y1="0" x2="1" y2="1"><stop stop-color="#ffac8e"/><stop offset=".55" stop-color="#ce6046"/><stop offset="1" stop-color="#713422"/></linearGradient>
      <linearGradient id="sky" x1="0" y1="0" x2="0" y2="1"><stop stop-color="#27365b"/><stop offset=".48" stop-color="#b86668"/><stop offset=".73" stop-color="#ffab79"/><stop offset="1" stop-color="#765069"/></linearGradient>
      <linearGradient id="river" x1="0" y1="0" x2="0" y2="1"><stop stop-color="#f7a97e"/><stop offset="1" stop-color="#365875"/></linearGradient>
    </defs><g font-family="DejaVu Sans, sans-serif">''']

def end(out, name):
    out.append('</g></svg>')
    svg = HERE / (name+".svg")
    svg.write_text("".join(out), encoding="utf-8")
    subprocess.run(["rsvg-convert", str(svg), "-o", str(HERE / (name+".png"))], check=True)

def brand(out):
    out += [rect(36,22,42,42,13,ACCENT),
            '<path d="M46 52 57 32 68 52Z" fill="none" stroke="#42211a" stroke-width="2.5" stroke-linejoin="round"/>',
            txt(90,40,"V-SHELL",22,INK,700),txt(91,58,"INICIO",11,MUTED,600)]
    for i, name in enumerate(("home","library","recent","notes","settings")):
        x=410+i*54
        if not i: out.append(rect(x,19,46,46,23,"#573128"))
        out.append(icon(name,x+12,30,22,ACCENT if not i else MUTED))

def status(out, x=1040, y=27):
    out += [icon("battery",x,y+4,24,ACCENT),txt(x+32,y+23,"61%",18,INK,500),
            f'<path d="M{x+86} {y+3}v23" stroke="{LINE}"/>',txt(x+100,y+23,"14:42",20,INK,600)]

def artwork(out, x, y):
    out.append(f'''<g transform="translate({x} {y}) scale(.83)">
      <path d="M12 279 102 204 320 190 330 270 186 294Z" fill="#432016"/>
      <path d="M12 279 68 222 232 175 330 203 184 281Z" fill="url(#art)"/>
      <path d="M68 222 98 151 330 110 232 175Z" fill="#542417"/>
      <path d="M98 151 330 110 227 190 68 222Z" fill="#bd6048"/>
      <path d="M98 151 70 62 330 14 245 105Z" fill="#713321"/>
      <path d="M98 151 175 65 285 0 330 0 330 110Z" fill="url(#art)"/>
    </g>''')

def home_content(out):
    out += [txt(40,120,"Inicio",32,INK,700),txt(160,118,"Tu espacio de juego",17,MUTED),
            rect(1034,91,208,42,21,TILE,LINE),icon("edit",1050,101,22,ACCENT),txt(1080,119,"Editar inicio",16,INK,600),
            rect(36,148,596,322,30,HERO),icon("library",63,172,36,INK),
            txt(63,263,"Biblioteca",40,INK,600),rect(65,279,48,4,2,ACCENT),
            txt(65,319,"Tus juegos y aplicaciones",18,INK),
            rect(63,403,180,42,21,ACCENT),txt(82,430,"Abrir biblioteca",16,"#401b14",700)]
    artwork(out, 344, 179)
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
            txt(36,677,"← ↑ ↓ →    Navegar      Enter    Abrir      E    Editar",15,MUTED),
            txt(1090,677,"V-SHELL  /  HOME",13,MUTED)]

def control(out, gaming=False):
    x=760
    # The same content is used in the connected and floating presentations.
    out += [rect(x+18,92,42,42,15,"#56372e"),icon("bell",x+27,101,24,ACCENT),
            txt(x+72,109,"Centro de control",23,INK,700),
            txt(x+72,130,"Estado y notificaciones",14,MUTED),
            rect(1207,93,38,38,19,TILE),txt(1217,119,"×",24,INK,500),
            rect(x+18,151,465,42,21,TILE),
            rect(x+22,155,176,34,17,"#573128"),txt(x+57,178,"Controles",16,ACCENT,600),
            txt(x+226,178,"Notificaciones",16,INK,600),rect(x+356,160,26,24,12,"#573128"),txt(x+364,177,"2",14,ACCENT,700)]
    for i,(ic,label,sub) in enumerate((("battery","Energía","61% · Equilibrado"),("network","Wi-Fi","Conectado"))):
        xx=x+18+i*238
        out += [rect(xx,205,227,65,20,TILE),rect(xx+10,216,42,42,15,"#54352c"),
                icon(ic,xx+19,225,24,ACCENT),txt(xx+62,232,label,17,INK,600),txt(xx+62,253,sub,13,MUTED)]
    out += [txt(x+18,300,"Notificaciones",19,INK,700),txt(x+352,300,"Ver todas",14,ACCENT,600),
            rect(x+18,311,465,72,20,TILE),rect(x+29,324,42,42,15,"#54352c"),icon("download",x+38,333,24,ACCENT),
            txt(x+83,339,"Descarga completada",17,INK,600),txt(x+83,362,"Biblioteca · hace 2 min",14,MUTED),
            rect(x+18,391,465,72,20,TILE),rect(x+29,404,42,42,15,"#54372e"),icon("message",x+38,413,24,ACCENT),
            txt(x+83,419,"Amigo conectado",17,INK,600),txt(x+83,442,"Lista de amigos · hace 5 min",14,MUTED),
            '<path d="M992 485h48" stroke="#90685b" stroke-width="4" stroke-linecap="round"/>']

def home(expanded):
    out=start()
    out += [rect(0,0,1280,720,0,"url(#wall)"),
            rect(12,72,1256,636,32,SURFACE,LINE,1),
            rect(0,0,1280,72,0,SURFACE)]
    brand(out);status(out)
    home_content(out)
    if expanded:
        # A single connected surface joins the top bar and right edge.
        out += ['<path d="M0 0H1280V720H1268V540Q1268 516 1244 516H784Q750 516 750 482V104Q750 72 718 72H0Z" fill="#2a1d19"/>',
                '<path d="M718 72Q750 72 750 104V482Q750 516 784 516H1244Q1268 516 1268 540V708" fill="none" stroke="#765044" stroke-width="1.5"/>']
        brand(out)
        status(out)
        control(out)
    else:
        out += ['<path d="M12 72H1268" stroke="#62423a"/>']
    end(out, "E-inicio-expandido" if expanded else "E-inicio-normal")

def pine(x,y,h,color):
    return f'<path d="M{x} {y-h}l{-h*.25} {h*.45}h{h*.12}l{-h*.2} {h*.28}h{h*.16}l{-h*.22} {h*.25}h{h*.78}l{-h*.22} {-h*.25}h{h*.16}l{-h*.2} {-h*.28}h{h*.12}Z" fill="{color}"/>'

def game_scene(out):
    out += [rect(0,0,1280,720,0,"url(#sky)"),
            '<circle cx="450" cy="252" r="76" fill="#ffc794" opacity=".88"/>',
            '<path d="M0 340 130 258 205 293 322 197 402 275 504 230 635 310 760 214 900 295 1045 205 1170 277 1280 238V540H0Z" fill="#785570"/>',
            '<path d="m205 293 117-96 80 78-67-38-19 13-20-10Z M760 214l140 81-92-46-21 9Z M1045 205l125 72-84-43-29 10Z" fill="#c78583"/>',
            '<path d="M0 385 130 310 237 348 368 271 501 357 638 292 759 364 910 295 1050 359 1190 302 1280 337V600H0Z" fill="#4b4966"/>',
            '<path d="M0 423Q145 335 288 392T540 392Q660 330 800 401T1050 379Q1170 336 1280 390V720H0Z" fill="#34394f"/>',
            '<path d="M0 463Q170 374 340 438T610 440Q760 382 890 442T1120 414Q1190 386 1280 412V720H0Z" fill="#26354a"/>',
            '<path d="M636 413Q565 462 688 494T745 573Q703 638 481 720H1038Q879 620 856 562T735 475Q638 445 650 413Z" fill="url(#river)"/>',
            '<path d="M0 490Q120 432 255 472T510 505L590 557Q471 637 400 720H0Z" fill="#202f40"/>',
            '<path d="M1280 467Q1150 417 1030 471T853 510Q933 584 1012 720H1280Z" fill="#1d2b3b"/>']
    rng=random.Random(6)
    for x in range(-10,550,15):
        y=476+int(0.14*x)+rng.randrange(-12,12)
        out.append(pine(x,y,rng.randrange(22,55),"#172636"))
    for x in range(900,1300,14):
        y=505-int(.10*(x-900))+rng.randrange(-10,12)
        out.append(pine(x,y,rng.randrange(25,65),"#172636"))
    out += ['<path d="M0 638Q160 550 298 605T503 682L455 720H0Z M1280 591Q1170 570 1090 625T1010 720H1280Z" fill="#152332"/>',
            txt(38,42,"VALLE DEL OCASO",17,"#ffe2c6",700),
            txt(38,65,"Exploración  ·  Mirador norte",13,"#f4c7b8"),
            rect(36,657,202,38,19,"#172637"),txt(52,682,"Salud",15,"#f7d6c2",600),
            rect(110,671,110,8,4,"#694955"),rect(110,671,87,8,4,"#ffad88"),
            txt(1180,681,"◉  24",16,"#f7d6c2",600)]

def game(expanded):
    out=start();game_scene(out)
    if expanded:
        out += [rect(750,14,516,510,36,"#211714","#9c6654",1.5),status]
        out.pop()  # status is drawn by the common header below
        out += [icon("battery",1040,31,24,ACCENT),txt(1072,50,"61%",18,INK,500),
                f'<path d="M1126 30v23" stroke="{LINE}"/>',txt(1140,50,"14:42",20,INK,600),
                f'<path d="M772 72H1244" stroke="{LINE}"/>']
        control(out, True)
    else:
        out += [rect(1005,16,260,54,27,"#211714","#765044",1),icon("bell",1020,31,23,ACCENT),
                txt(1052,48,"Descarga lista",15,INK,600),txt(1192,48,"14:42",15,MUTED)]
    end(out, "E-juego-expandido" if expanded else "E-juego-compacto")

if __name__ == "__main__":
    home(False);home(True);game(False);game(True)
