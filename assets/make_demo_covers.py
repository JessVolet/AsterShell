"""Original demo covers for the lock-screen preview."""
from pathlib import Path
import subprocess
import math
import tempfile
from PIL import Image, ImageFilter, ImageDraw

root=Path(__file__).parent
palettes=[
    ("#1c2156","#f15e97","#54e4df"),
    ("#163d57","#fd976f","#90e4d2"),
    ("#32204d","#a579ed","#f5c879")
]
for i,(dark,hot,light) in enumerate(palettes):
    grid="".join(f'<path d="M{n} 155 L{256+(n-256)*3} 512"/>' for n in range(-200,750,32))
    grid+="".join(f'<path d="M0 {y}H512"/>' for y in (170,185,205,230,262,302,355,420,500))
    svg=f'''<svg xmlns="http://www.w3.org/2000/svg" width="512" height="512">
<defs><linearGradient id="b" x2="0" y2="1"><stop stop-color="{dark}"/><stop offset=".65" stop-color="{hot}"/><stop offset="1" stop-color="{dark}"/></linearGradient></defs>
<path fill="url(#b)" d="M0 0h512v512H0z"/>
<circle cx="310" cy="162" r="94" fill="{light}"/>
<path fill="{dark}" d="M0 230l80-95 65 69 70-80 82 103 71-71 144 97v45H0z"/>
<path fill="{dark}" d="M0 253l100-44 90 41 85-42 97 43 140-49v310H0z"/>
<g fill="none" stroke="{hot}" stroke-width="2" opacity=".8">{grid}</g>
<path d="M28 36h104" stroke="{light}" stroke-width="6"/>
</svg>'''
    (root/f"demo-cover-{i}.svg").write_text(svg)
    with tempfile.TemporaryDirectory() as tmp:
        png=Path(tmp)/"cover.png"
        subprocess.run(["rsvg-convert",str(root/f"demo-cover-{i}.svg"),"-o",str(png)],check=True)
        image=Image.open(png).convert("RGB")
        image.save(root/f"demo-cover-{i}.png")
        # Software-renderer fallbacks for the blurred backdrop and scalloped cover.
        width,height=540,270
        image=image.resize((width,width)).crop((0,135,width,405)).filter(ImageFilter.GaussianBlur(25))
        mask=Image.new("L",image.size,0)
        ImageDraw.Draw(mask).rounded_rectangle((0,0,width-1,height-1),radius=26,fill=255)
        image.putalpha(mask)
        image.save(root/f"demo-blur-{i}.png")
        mini=Image.open(root/f"demo-cover-{i}.png").convert("RGB")
        mini=mini.resize((390,390)).crop((0,163,390,227)).filter(ImageFilter.GaussianBlur(16))
        miniMask=Image.new("L",mini.size,0)
        ImageDraw.Draw(miniMask).rounded_rectangle((0,0,389,63),radius=32,fill=255)
        mini.putalpha(miniMask)
        mini.save(root/f"demo-mini-blur-{i}.png")
        size=1024
        mask=Image.new("L",(size,size),0)
        points=[]
        for n in range(720):
            angle=2*math.pi*n/720
            radius=size*(.465+.025*math.cos(12*angle))
            points.append((size/2+radius*math.cos(angle),size/2+radius*math.sin(angle)))
        ImageDraw.Draw(mask).polygon(points,fill=255)
        cover=Image.open(root/f"demo-cover-{i}.png").convert("RGBA")
        cover.putalpha(mask.resize(cover.size,Image.Resampling.LANCZOS))
        cover.save(root/f"demo-scallop-{i}.png")
