"""Generate the original vector landscape and interface icons."""
from pathlib import Path
import math
import random

out = Path(__file__).parent
random.seed(14)
svg = ['''<svg xmlns="http://www.w3.org/2000/svg" width="600" height="324" viewBox="0 0 600 324">
<defs>
 <linearGradient id="sky" x2="0" y2="1"><stop stop-color="#102c3a"/><stop offset=".55" stop-color="#247078"/><stop offset="1" stop-color="#142b38"/></linearGradient>
 <linearGradient id="sun" x2="0" y2="1"><stop stop-color="#ffe0a0"/><stop offset="1" stop-color="#ef8562"/></linearGradient>
 <linearGradient id="veil"><stop stop-color="#102a35"/><stop offset=".36" stop-color="#102a35" stop-opacity=".98"/><stop offset=".66" stop-color="#102a35" stop-opacity=".20"/><stop offset="1" stop-color="#102a35" stop-opacity="0"/></linearGradient>
 <clipPath id="round"><rect width="600" height="324" rx="18"/></clipPath>
 <clipPath id="disc"><circle cx="450" cy="112" r="69"/></clipPath>
</defs>
<g clip-path="url(#round)"><path fill="url(#sky)" d="M0 0h600v324H0z"/>''']
for i in range(46):
    x, y = random.randrange(220, 600), random.randrange(8, 130)
    svg.append(f'<circle cx="{x}" cy="{y}" r="{random.choice([.65, .9, 1.15])}" fill="#b0ded0" opacity=".52"/>')
svg.append('<circle cx="450" cy="112" r="69" fill="url(#sun)"/>')
for y in range(126, 186, 8):
    svg.append(f'<path d="M375 {y}h150" stroke="#27646b" stroke-width="2" clip-path="url(#disc)" opacity=".8"/>')
svg.append('<path d="M0 218L70 188 125 203 202 161 262 191 328 141 370 167 405 141 447 177 505 128 561 163 600 145V324H0Z" fill="#428a88"/>')
svg.append('<path d="M0 236L95 204 160 215 238 169 287 196 344 159 385 182 425 162 477 195 529 151 572 176 600 165V324H0Z" fill="#27616b"/>')
svg.append('<path d="M344 159l-20 30 20-12 14 9 27-4z M529 151l-26 33 25-17 17 8 27 1z M425 162l-19 22 20-11 20 12z" fill="#70aaa0"/>')
svg.append('<path d="M0 259L82 222 153 242 225 208 280 232 338 197 395 224 452 189 506 222 560 192 600 204V324H0Z" fill="#194551"/>')
svg.append('<path d="M0 279L76 251 146 263 216 236 271 252 330 225 397 254 463 222 518 243 570 215 600 224V324H0Z" fill="#14333f"/>')
for j in range(12):
    y = 251 + j * 6
    pts = []
    for x in range(0, 611, 10):
        yy = y + 7 * math.sin(x / 42 + j * .17) + 3 * math.sin(x / 19 + j * .23)
        pts.append(f'{x},{yy:.1f}')
    svg.append(f'<polyline points="{" ".join(pts)}" fill="none" stroke="#5e9992" stroke-width=".8" opacity=".38"/>')
svg.append('<path fill="url(#veil)" d="M0 0h600v324H0z"/></g></svg>')
(out / 'horizon.svg').write_text('\n'.join(svg))
icons = {
 'brand': '<path d="M12 2 3 19h5l4-8 4 8h5z"/><path d="M9 19h6"/>',
 'library': '<rect x="3" y="5" width="18" height="14" rx="4"/><path d="M8 9v6m-3-3h6m5-2h.1m2 3h.1"/>',
 'settings': '<path d="M9 3h6l1 3 3 1 2 4-2 3v4l-4 2-3-2-3 2-4-2v-4l-2-3 2-4 3-1z"/><circle cx="12" cy="12" r="3"/>',
 'clock': '<circle cx="12" cy="12" r="9"/><path d="M12 7v5l4 2"/>',
 'battery': '<rect x="2" y="7" width="17" height="10" rx="2"/><path d="M22 10v4M6 10v4m4-4v4m4-4v4"/>',
 'recent': '<path d="M3 12a9 9 0 1 0 3-7L3 8m0-5v5h5"/><path d="M12 7v5l4 2"/>',
 'connections': '<path d="M2 8a16 16 0 0 1 20 0M5 12a11 11 0 0 1 14 0m-11 4a6 6 0 0 1 8 0"/><circle cx="12" cy="19" r="1"/>',
 'audio': '<path d="M3 9h4l5-4v14l-5-4H3zM16 9a5 5 0 0 1 0 6m3-9a9 9 0 0 1 0 12"/>',
 'notes': '<rect x="5" y="3" width="14" height="18" rx="2"/><path d="M8 8h8m-8 4h8m-8 4h5"/>',
 'edit': '<path d="m4 16 12-12 4 4L8 20H4zM13 7l4 4"/>',
 'arrow': '<path d="M4 12h15m-6-6 6 6-6 6"/>',
 'grid': '<rect x="3" y="3" width="7" height="7" rx="1"/><rect x="14" y="3" width="7" height="7" rx="1"/><rect x="3" y="14" width="7" height="7" rx="1"/><rect x="14" y="14" width="7" height="7" rx="1"/>',
 'check': '<path d="m4 12 5 5L20 6"/>',
}
for name, paths in icons.items():
    (out / (name + '.svg')).write_text(f'<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="#ffffff" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round">{paths}</svg>')
