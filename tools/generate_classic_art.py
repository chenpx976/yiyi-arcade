"""Reproducible original SVG artwork; no external fonts or downloaded assets."""
from pathlib import Path
import json
ROOT = Path(__file__).resolve().parents[1] / 'assets' / 'classics'
ROOT.mkdir(exist_ok=True)
COLORS = ['#e88d73','#e9bd62','#81ab85','#79b7c4','#a394c5','#d58da3','#a9bd67','#c59269']
shapes = [
'<path d="M50 26C18 10 10 55 31 77Q50 91 69 77C90 55 82 10 50 26Z" fill="#e88d73"/><path d="M50 26Q47 12 61 8" stroke="#567c55" stroke-width="6" fill="none"/><ellipse cx="67" cy="17" rx="14" ry="7" fill="#83a86a" transform="rotate(-24 67 17)"/>',
'<path d="M20 67Q32 43 50 22Q68 43 80 67Z" fill="#efc466" stroke="#f8e0a2" stroke-width="6"/><circle cx="50" cy="51" r="4" fill="#8e6343"/><circle cx="39" cy="65" r="3" fill="#8e6343"/><circle cx="61" cy="65" r="3" fill="#8e6343"/>',
'<ellipse cx="50" cy="59" rx="32" ry="24" fill="#80b58c"/><circle cx="32" cy="35" r="15" fill="#80b58c"/><circle cx="68" cy="35" r="15" fill="#80b58c"/><circle cx="32" cy="33" r="8" fill="#fff9e8"/><circle cx="68" cy="33" r="8" fill="#fff9e8"/><circle cx="34" cy="33" r="3" fill="#304b43"/><circle cx="66" cy="33" r="3" fill="#304b43"/><path d="M39 64Q50 73 61 64" fill="none" stroke="#304b43" stroke-width="3"/>',
'<path d="M22 52L9 35V71L22 57" fill="#edbc64"/><ellipse cx="52" cy="53" rx="31" ry="23" fill="#79b7c4"/><path d="M43 33L54 14L66 34" fill="#6095ab"/><circle cx="68" cy="48" r="6" fill="#fff9e8"/><circle cx="70" cy="48" r="3" fill="#304b43"/>',
'<ellipse cx="34" cy="27" rx="11" ry="23" fill="#a394c5"/><ellipse cx="65" cy="27" rx="11" ry="23" fill="#a394c5"/><circle cx="50" cy="59" r="31" fill="#c5b8dd"/><ellipse cx="33" cy="24" rx="5" ry="14" fill="#f2d3cf"/><ellipse cx="65" cy="24" rx="5" ry="14" fill="#f2d3cf"/><circle cx="39" cy="57" r="3" fill="#304b43"/><circle cx="61" cy="57" r="3" fill="#304b43"/><path d="M45 65L55 65L50 71Z" fill="#cb8b94"/>',
'<path d="M23 43L24 15L44 33M56 33L77 15L78 44" fill="#d58da3"/><circle cx="50" cy="57" r="31" fill="#edb9bd"/><circle cx="39" cy="53" r="3" fill="#304b43"/><circle cx="61" cy="53" r="3" fill="#304b43"/><path d="M45 63L55 63L50 68Z" fill="#b77c84"/><path d="M31 64L13 60M31 70L13 73M69 64L87 60M69 70L87 73" stroke="#b77c84" stroke-width="3"/>',
'<path d="M50 9L62 34L89 38L69 58L74 86L50 73L26 86L31 58L11 38L38 34Z" fill="#e8c26b"/><circle cx="41" cy="49" r="3" fill="#826b42"/><circle cx="59" cy="49" r="3" fill="#826b42"/><path d="M43 59Q50 66 57 59" stroke="#826b42" stroke-width="3" fill="none"/>',
'<circle cx="27" cy="31" r="15" fill="#b58b68"/><circle cx="73" cy="31" r="15" fill="#b58b68"/><ellipse cx="50" cy="57" rx="34" ry="31" fill="#cea581"/><ellipse cx="50" cy="65" rx="18" ry="14" fill="#f4ddba"/><circle cx="37" cy="50" r="3" fill="#304b43"/><circle cx="63" cy="50" r="3" fill="#304b43"/><ellipse cx="50" cy="61" rx="6" ry="4" fill="#735840"/>'
]
def svg(body, w=100, h=100):
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {w} {h}">{body}</svg>\n'
for i, shape in enumerate(shapes):
    (ROOT / f'icon_{i}.svg').write_text(svg(shape))
def icon(i, x, y, scale=1):
    return f'<g transform="translate({x} {y}) scale({scale})">{shapes[i]}</g>'
def rect(x,y,w,h,c,r=14):
    return f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{r}" fill="{c}"/>'
covers = {}
covers['tetris'] = ''.join(rect(92+x*64,105+y*64,58,58,COLORS[k]) for x,y,k in [(0,3,0),(1,3,0),(2,3,1),(3,3,1),(2,2,1),(3,2,1),(0,2,2),(0,1,2),(1,2,2),(2,0,4),(3,0,4),(3,1,4),(4,1,4)])
covers['bubble'] = ''.join(f'<circle cx="{92+x*66+(y%2)*30}" cy="{104+y*58}" r="29" fill="{COLORS[(x+y)//2%5]}"/><circle cx="{84+x*66+(y%2)*30}" cy="{94+y*58}" r="8" fill="#ffffff66"/>' for y in range(4) for x in range(5)) + '<path d="M256 424L289 321" stroke="#81ab85" stroke-width="5" stroke-dasharray="7 10"/>' + '<circle cx="256" cy="424" r="29" fill="#81ab85"/>'
covers['mole'] = ''.join(f'<ellipse cx="{x+50}" cy="{y+76}" rx="65" ry="23" fill="#b9c8a0"/>'+icon(7,x,y,1) for x,y in [(95,130),(285,130),(190,300)])
covers['breakout'] = ''.join(rect(62+x*80,98+y*42,72,32,COLORS[y],8) for x in range(5) for y in range(4)) + rect(178,408,156,20,'#668f86',10) + '<path d="M258 390L328 280" stroke="#dcac65" stroke-width="5" stroke-dasharray="6 10"/><circle cx="328" cy="280" r="16" fill="#e9bd62"/>'
covers['sokoban'] = ''.join(rect(82+x*87,92+y*87,78,78,'#c6d5bb' if x==0 or y==0 else '#f4eddb',8) for y in range(4) for x in range(4)) + ''.join(rect(x,y,72,72,'#d3a272',8)+f'<path d="M{x+10} {y+10}L{x+62} {y+62}M{x+62} {y+10}L{x+10} {y+62}" stroke="#efcba1" stroke-width="6"/>' for x,y in [(174,185),(261,272)])+icon(4,167,267,.8)
covers['link'] = ''.join(rect(60+x*98,100+y*102,88,90,'#fffaf0',14)+icon((x+y)%4,65+x*98,104+y*102,.78) for y in range(3) for x in range(4)) + '<path d="M100 144V67H396V144" fill="none" stroke="#76a58a" stroke-width="6" stroke-linejoin="round"/>'
covers['spot'] = rect(45,105,200,300,'#dce8ca',20)+rect(267,105,200,300,'#dce8ca',20)+icon(4,92,154,1)+icon(5,314,154,1)+icon(0,104,291,.7)+icon(0,326,291,.7)+'<circle cx="365" cy="205" r="61" fill="none" stroke="#e1a764" stroke-width="7"/>'
covers['mines'] = ''.join(rect(82+x*88,86+y*88,80,80,'#fff7e6' if x+y<3 else '#a4bd92',12) for y in range(4) for x in range(4)) + '<path d="M302 375V316L345 331L302 346" fill="#e88d73" stroke="#74684f" stroke-width="5"/>' + ''.join(f'<circle cx="{x}" cy="{y}" r="7" fill="#729b8a"/>' for x,y in [(121,128),(209,216),(121,304),(209,128),(297,128)])
for key, body in covers.items():
    background = rect(0,0,512,512,'#edf0df',36)+'<circle cx="437" cy="63" r="92" fill="#f8dfaa" opacity=".45"/><ellipse cx="100" cy="480" rx="180" ry="55" fill="#cdddbb" opacity=".6"/>'
    (ROOT / f'{key}.svg').write_text(svg(background + body,512,512))
(ROOT/'provenance.json').write_text(json.dumps({'author':'Codex for Yiyi Arcade','method':'Original deterministic SVG geometry, generated by tools/generate_classic_art.py; no image model or external source assets','license':'CC0-1.0','brief':'Warm storybook colors, rounded silhouettes, eight classic games; original fruit and animal icons shared by covers and playfields. No text embedded in artwork.','files':[p.name for p in sorted(ROOT.glob('*.svg'))]},ensure_ascii=False,indent=2)+'\n')
