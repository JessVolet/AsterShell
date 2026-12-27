"""Generate the original V-Shell lock-screen landscape (SVG source)."""
from pathlib import Path
import math
import random

rng = random.Random(27)
out = ['''<svg xmlns="http://www.w3.org/2000/svg" width="1600" height="900" viewBox="0 0 1600 900">
<defs>
 <linearGradient id="sky" x2="0" y2="1"><stop stop-color="#111c3c"/><stop offset=".35" stop-color="#575282"/><stop offset=".62" stop-color="#e48c91"/><stop offset=".76" stop-color="#ffc59a"/><stop offset="1" stop-color="#635b87"/></linearGradient>
 <radialGradient id="glow"><stop stop-color="#ffdb9d" stop-opacity=".8"/><stop offset="1" stop-color="#ff9d92" stop-opacity="0"/></radialGradient>
 <linearGradient id="sun" x2="0" y2="1"><stop stop-color="#fff0c4"/><stop offset="1" stop-color="#f58b81"/></linearGradient>
 <linearGradient id="lake" x2="0" y2="1"><stop stop-color="#937b9b"/><stop offset=".35" stop-color="#4c5d84"/><stop offset="1" stop-color="#172b50"/></linearGradient>
 <linearGradient id="reflection" x2="0" y2="1"><stop stop-color="#ffc29b" stop-opacity=".85"/><stop offset="1" stop-color="#ff9c91" stop-opacity="0"/></linearGradient>
 <clipPath id="disc"><circle cx="1110" cy="357" r="94"/></clipPath>
</defs>
<path fill="url(#sky)" d="M0 0h1600v900H0z"/>
<ellipse cx="1110" cy="365" rx="460" ry="235" fill="url(#glow)"/>
''']
for _ in range(230):
    x, y = rng.randrange(1600), rng.randrange(300)
    r, opacity = rng.choice([.55,.8,1.1,1.5]), rng.uniform(.15,.55)
    out.append(f'<circle cx="{x}" cy="{y}" r="{r}" fill="#fff2dc" opacity="{opacity:.2f}"/>')
out.append('<circle cx="1110" cy="357" r="94" fill="url(#sun)"/>')
for y in range(370,453,9):
    out.append(f'<path d="M1000 {y}h220" stroke="#e78283" stroke-width="2" opacity=".42" clip-path="url(#disc)"/>')

def ridge(base, amplitude, color, seed):
    rand = random.Random(seed)
    points = []
    for x in range(-40, 1681, 40):
        y = base + amplitude*(.43*math.sin(x/123+seed)+.25*math.sin(x/53+seed*2)+rand.uniform(-.28,.28))
        points.append((x,round(y)))
    d = 'M'+' L'.join(f'{x} {y}' for x,y in points)+' L1680 740 L-40 740 Z'
    out.append(f'<path fill="{color}" d="{d}"/>')
    return points

ridge(465,62,"#766687",4)
points = ridge(505,91,"#554f77",7)
for i in range(2,len(points)-2):
    x,y=points[i]
    if y < points[i-1][1] and y < points[i+1][1]:
        out.append(f'<path d="M{x} {y} L{x+34} {y+48} L{x+5} {y+25} L{x-12} {y+31}Z" fill="#a87991" opacity=".52"/>')
ridge(550,72,"#36476b",11)
ridge(590,55,"#273c5c",15)
out.append('<path fill="url(#lake)" d="M0 607 Q450 580 800 607 T1600 595 V900H0Z"/>')
out.append('<path fill="url(#reflection)" d="M1080 606 Q1125 700 1190 900H900 Q1060 695 1080 606Z"/>')
for _ in range(600):
    y=rng.uniform(613,900); x=rng.uniform(0,1600); length=rng.uniform(3,32)*(y/900)
    color="#f5af9c" if abs(x-1080)<(y-560)*.45 else rng.choice(["#a6a0b6","#7289a5","#26395b"])
    out.append(f'<path d="M{x:.1f} {y:.1f}h{length:.1f}" stroke="{color}" stroke-width="{rng.uniform(.6,1.8):.1f}" opacity="{rng.uniform(.12,.4):.2f}"/>')
out.append('<path d="M0 617 Q90 600 170 628 T350 656 Q270 674 0 688Z" fill="#20354e"/>')
out.append('<path d="M1600 619 Q1510 595 1420 632 T1260 657 Q1390 681 1600 692Z" fill="#20354e"/>')
out.append('</svg>')
Path(__file__).with_name("lock-landscape.svg").write_text("\n".join(out))
