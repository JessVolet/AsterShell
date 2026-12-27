"""Glass studies for the V-Shell states. Requires rsvg-convert."""
from pathlib import Path
import subprocess
from render import rect, txt, icon, icons
from render_states import home_grid, game_scene
from render_island import brand

HERE = Path(__file__).resolve().parent
INK = "#fff1fa"
MUTED = "#ead0e3"
PINK = "#ffa8ce"
EDGE = "#f5c7e4"
DARK = "#291a30"
icons.update({
    "bell": '<path d="M5 17h14l-2-3V9a5 5 0 0 0-10 0v5Zm5 3h4"/>',
    "camera": '<path d="M3 7h5l2-3h4l2 3h5v13H3Z"/><circle cx="12" cy="13" r="4"/>',
    "trophy": '<path d="M7 3h10v7a5 5 0 0 1-10 0Zm0 2H3v3q0 4 4 4m10-7h4v3q0 4-4 4m-5 3v5m-4 1h8"/>',
    "exit": '<path d="M10 4H4v16h6m-1-8h12m-5-5 5 5-5 5"/>',
    "sliders": '<path d="M4 7h16M4 17h16"/><circle cx="9" cy="7" r="2"/><circle cx="15" cy="17" r="2"/>',
    "heart": '<path d="M12 20 4 12Q0 6 6 4q4-1 6 3 2-4 6-3 6 2 2 8Z"/>',
    "volume": '<path d="M3 9h4l5-4v14l-5-4H3Zm13-1q4 4 0 8"/>',
})

DEFS = '''<defs>
  <linearGradient id="wallbase" x1="0" y1="0" x2="1" y2="1">
    <stop stop-color="#4e2c62"/><stop offset=".32" stop-color="#bc518e"/>
    <stop offset=".65" stop-color="#ef779e"/><stop offset="1" stop-color="#704d9c"/>
  </linearGradient>
  <linearGradient id="glass" x1="0" y1="0" x2="1" y2="1">
    <stop stop-color="#47283f" stop-opacity=".78"/>
    <stop offset="1" stop-color="#231b32" stop-opacity=".82"/>
  </linearGradient>
  <linearGradient id="sky" x1="0" y1="0" x2="0" y2="1">
    <stop stop-color="#27365b"/><stop offset=".48" stop-color="#b86668"/>
    <stop offset=".73" stop-color="#ffab79"/><stop offset="1" stop-color="#765069"/>
  </linearGradient>
  <linearGradient id="river" x1="0" y1="0" x2="0" y2="1">
    <stop stop-color="#f7a97e"/><stop offset="1" stop-color="#365875"/>
  </linearGradient>
  <filter id="wallblur" x="-30%" y="-45%" width="160%" height="190%">
    <feGaussianBlur stdDeviation="32"/>
  </filter>
  <filter id="frost" x="-5%" y="-8%" width="110%" height="116%">
    <feGaussianBlur stdDeviation="18"/>
  </filter>
  <g id="wall">
    <path d="M0 0H1280V720H0Z" fill="url(#wallbase)"/>
    <g filter="url(#wallblur)">
      <path d="M-100 300Q150 10 410 160T850 80T1390 10V190Q1060 100 790 260T300 255T-100 450Z" fill="#f98cac" opacity=".88"/>
      <path d="M-100 560Q180 320 405 450T850 340T1400 260V410Q1070 360 830 510T350 550T-100 710Z" fill="#ea698a" opacity=".9"/>
      <path d="M-90 740Q210 510 450 620T860 565T1370 425V760H-90Z" fill="#7659a6" opacity=".85"/>
      <ellipse cx="1090" cy="640" rx="210" ry="105" fill="#ff9dbb" opacity=".7"/>
    </g>
  </g>
</defs>'''

def start():
    return ['<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" width="1280" height="720" viewBox="0 0 1280 720">',
            DEFS,'<g font-family="DejaVu Sans, sans-serif">']

def end(out,name):
    out.append('</g></svg>')
    svg=HERE/(name+".svg")
    svg.write_text("".join(out),encoding="utf-8")
    subprocess.run(["rsvg-convert",str(svg),"-o",str(HERE/(name+".png"))],check=True)

def use(name, extra=""):
    return f'<use xlink:href="#{name}" {extra}/>'

def glass_shape(path, source="wall", tint="url(#glass)", outline=True):
    # Blur the scene behind the clipped surface, then apply its tint.
    return [f'<defs><clipPath id="clip{source}{len(path)}"><path d="{path}"/></clipPath></defs>',
            f'<g clip-path="url(#clip{source}{len(path)})">',
            use(source,'filter="url(#frost)"'),
            f'<path d="{path}" fill="{tint}"/>','</g>'] + (
            [f'<path d="{path}" fill="none" stroke="{EDGE}" stroke-opacity=".27" stroke-width="1.5"/>']
            if outline else [])

def pill_status(out,x,y,large=False):
    if large:
        out += [rect(x,y,45,45,16,"#62394f"),icon("battery",x+10,y+10,25,PINK),
                txt(x+56,y+19,"61%",18,INK,700),txt(x+56,y+37,"Energía",12,MUTED),
                f'<path d="M{x+130} {y+5}v35" stroke="{EDGE}" stroke-opacity=".25"/>',
                txt(x+145,y+29,"14:42",23,INK,700),icon("bell",x+220,y+10,24,PINK),
                f'<circle cx="{x+244}" cy="{y+9}" r="4" fill="{PINK}"/>']
    else:
        out += [icon("battery",x,y+4,23,PINK),txt(x+30,y+23,"61%",17,INK,600),
                f'<path d="M{x+76} {y+3}v22" stroke="{EDGE}" stroke-opacity=".35"/>',
                txt(x+88,y+23,"14:42",19,INK,700),icon("bell",x+151,y+4,23,PINK),
                f'<circle cx="{x+174}" cy="{y+4}" r="3.5" fill="{PINK}"/>']

def home_base():
    out=[use("wall")]
    path='M48 78H904Q924 78 924 58V39Q924 12 951 12H1240Q1268 12 1268 40V668Q1268 708 1228 708H52Q12 708 12 668V118Q12 78 48 78Z'
    out += glass_shape(path)
    out += [rect(36,20,42,42,13,PINK),
            '<path d="M46 50 57 30 68 50Z" fill="none" stroke="#44243b" stroke-width="2.5" stroke-linejoin="round"/>',
            txt(90,38,"V-SHELL",22,INK,700),txt(91,57,"INICIO",11,MUTED,600)]
    for i,ic in enumerate(("home","library","recent","notes","settings")):
        x=398+54*i
        if i==0:
            out.append(rect(x,20,46,42,21,"#774560"))
        out.append(icon(ic,x+12,30,22,PINK if i==0 else MUTED))
    pill_status(out,950,28,True)
    out += [txt(40,126,"Inicio",32,INK,700),txt(160,123,"Tu espacio de juego",17,MUTED)]
    # A lightly translucent hero and widgets share the canvas.
    out += [rect(36,158,596,312,30,"#81364f"),
            '<path d="M66 159H602Q631 159 631 189V439Q631 469 602 469H66Q37 469 37 439V189Q37 159 66 159Z" fill="#ef8db9" opacity=".12"/>',
            icon("library",63,181,35,INK),txt(63,268,"Biblioteca",40,INK,700),
            rect(65,285,48,4,2,PINK),txt(65,325,"Tus juegos y aplicaciones",18,INK),
            rect(63,404,180,42,21,PINK),txt(82,431,"Abrir biblioteca",16,"#402037",700)]
    out += ['''<g transform="translate(346 188) scale(.80)">
       <path d="M12 279 102 204 320 190 330 270 186 294Z" fill="#54263e"/>
       <path d="M12 279 68 222 232 175 330 203 184 281Z" fill="#c95889"/>
       <path d="M68 222 98 151 330 110 232 175Z" fill="#743254"/>
       <path d="M98 151 330 110 227 190 68 222Z" fill="#e878a4"/>
       <path d="M98 151 70 62 330 14 245 105Z" fill="#9d426a"/>
       <path d="M98 151 175 65 285 0 330 0 330 110Z" fill="#ffa5c8"/>
    </g>''']
    tiles=[(646,158,294,148,"clock","14:42","sáb 26 dic"),
           (950,158,294,148,"settings","Ajustes","Preferencias"),
           (646,318,294,152,"battery","Energía","61% de carga"),
           (950,318,294,152,"recent","Recientes","Actividad reciente"),
           (36,482,294,154,"network","Conexiones","Red y Bluetooth"),
           (342,482,290,154,"audio","Audio","Salida de sonido"),
           (646,482,294,154,"notes","Notas","Notas rápidas"),
           (950,482,294,154,"home","Diseño","Tema y cuadrícula")]
    for x,y,w,h,ic,label,sub in tiles:
        out += [f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="26" fill="#55364e" fill-opacity=".68" stroke="#edb9db" stroke-opacity=".12"/>',
                rect(x+18,y+15,40,40,15,"#74465f"),icon(ic,x+26,y+23,24,PINK),
                txt(x+20,y+87,label,24,INK,700),txt(x+20,y+117,sub,16,MUTED)]
        if ic=="battery":
            out += [rect(x+20,y+h-15,w-40,4,2,"#85546e"),rect(x+20,y+h-15,(w-40)*.61,4,2,PINK)]
    out += [f'<path d="M36 652H1244" stroke="{EDGE}" stroke-opacity=".22"/>',
            txt(36,680,"← ↑ ↓ →    Navegar      Enter    Abrir",15,MUTED),
            txt(1048,680,"Mantener pulsado para editar",13,MUTED)]
    return out

def home(expanded=False):
    out=start()
    scene=home_base()
    out += ['<defs><g id="homeScene">',"".join(scene),'</g></defs>',use("homeScene")]
    if expanded:
        path='M718 78Q750 78 750 110V480Q750 516 786 516H1240Q1268 516 1268 544V40Q1268 12 1240 12H946Q916 12 916 42V54Q916 78 890 78Z'
        out += glass_shape(path,"homeScene",outline=False)
        out += [txt(946,43,"Control",17,INK,700),icon("battery",1025,29,22,PINK),
                txt(1054,44,"61%",16,INK,600),txt(1110,44,"14:42",18,INK,700),icon("bell",1212,28,23,PINK),
                txt(774,116,"Energía",23,INK,700),txt(774,139,"Estado de la batería",14,MUTED),
                rect(774,153,468,132,20,"#52344b"),
                '<path d="M794 153H1060V285H794Q774 285 774 265V173Q774 153 794 153Z" fill="#f69bc4"/>',
                txt(791,178,"Carga pendiente",15,"#392038",600),txt(791,253,"61%",52,"#392038",700),
                icon("heart",1075,221,23,PINK),txt(1108,239,"Salud 90%",14,INK,600)]
        for i,(label,ic) in enumerate((("Ahorro","moon"),("Equilibrado","sliders"),("Rendimiento","sliders"))):
            x=774+i*158
            out += [rect(x,297,152,40,20,PINK if i==1 else "#57384e"),
                    txt(x+16,323,label,15,"#402039" if i==1 else INK,700 if i==1 else 500)]
        out += [rect(774,350,468,48,17,"#3b293c"),icon("volume",790,362,22,PINK),
                txt(823,380,"Volumen",15,INK,600),rect(910,372,246,6,3,"#78566d"),
                rect(910,372,118,6,3,PINK),txt(1170,380,"48%",15,INK,600),
                f'<path d="M774 414H1242" stroke="{EDGE}" stroke-opacity=".24"/>',
                icon("bell",778,431,23,PINK),txt(812,450,"Notificaciones",18,INK,700),
                rect(774,460,468,40,15,"#52344b"),txt(790,485,"Descarga completada  ·  hace 2 min",15,INK,500)]
    end(out,"G-inicio-isla" if expanded else "G-inicio-vidrio")

def overlay():
    out=start()
    scene=[];game_scene(scene)
    scene=[part for part in scene if "VALLE DEL OCASO" not in part and "Exploración" not in part]
    out += ['<defs><g id="gameScene">',"".join(scene),'</g></defs>',use("gameScene")]
    # One frame and header, with the game visible through the glass.
    out += ['<defs><clipPath id="frameClip"><path clip-rule="evenodd" d="M30 8H1250Q1272 8 1272 30V690Q1272 712 1250 712H30Q8 712 8 690V30Q8 8 30 8Z M22 82V686Q22 698 34 698H1246Q1258 698 1258 686V82Z"/></clipPath></defs>',
            '<g clip-path="url(#frameClip)">',use("gameScene",'filter="url(#frost)"'),
            '<path d="M0 0H1280V720H0Z" fill="url(#glass)"/>','</g>',
            '<path d="M22 82H1258" stroke="#f5c7e4" stroke-opacity=".30"/>',
            rect(32,20,46,46,15,"#75435f"),icon("library",41,29,28,PINK),
            txt(91,39,"Valle del Ocaso",21,INK,700),txt(91,61,"Tiempo jugado · 2 h 18 min",14,MUTED)]
    for i,(ic,label) in enumerate((("sliders","Opciones"),("camera","Captura"),("trophy","Logros"),("exit","Salir"))):
        x=350+i*142
        out += [rect(x,24,132,38,19,"#67415a"),icon(ic,x+12,32,21,PINK),txt(x+40,49,label,15,INK,600)]
    pill_status(out,1035,27)
    end(out,"G-overlay-vidrio")

if __name__=="__main__":
    home();home(True);overlay()
