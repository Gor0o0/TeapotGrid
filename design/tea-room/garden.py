"""Generate the lightweight SVG backdrop for the rose-garden startup scene."""
from pathlib import Path
from math import *
from random import Random
from persp import p
rng=Random(513)
out=[]
def a(s):out.append(s)
def shp(pairs,fill,op=1,stroke='none',sw=1):
 return '<polygon points="'+' '.join(f'{x:.2f},{y:.2f}' for x,y in pairs)+f'" fill="{fill}" opacity="{op}" stroke="{stroke}" stroke-width="{sw}" stroke-linejoin="round"/>'
def tile(x,z):
 return [p((i,0,j)) for i,j in [(x,z),(x+1,z),(x+1,z+1),(x,z+1)]]
def oval(x,y,rx,ry,col,op=1):
 return f'<ellipse cx="{x:.2f}" cy="{y:.2f}" rx="{rx:.2f}" ry="{ry:.2f}" fill="{col}" opacity="{op}"/>'
def leaf(x,y,s,ang,c,op=1):
 return f'<path transform="translate({x:.1f} {y:.1f}) rotate({ang:.1f}) scale({s:.2f})" d="M-7 0C-2-9 10-12 21-4 14 5 0 7-7 0Z" fill="{c}" opacity="{op}"/>'
def rose(x,y,s,ang,dim=1):
 return f'''<g transform="translate({x:.1f} {y:.1f}) rotate({ang:.1f}) scale({s:.2f})" opacity="{dim}">
 <path d="M-13 3Q-20-5-12-12-10-19 0-17 8-20 13-13 20-11 20-2 23 5 13 10 5 19-4 14-14 16-16 7Z" fill="#6d203e" stroke="#351927" stroke-width="1.3"/>
 <path d="M-13-3Q-11-14-2-12 6-16 12-10 18-7 16 1 11 0 10 7 3 14-4 8-11 9-13-3Z" fill="#b14561"/>
 <path d="M-11-8q5-6 12 0 8-7 13 1-3 10-10 12-11 1-15-13Z" fill="#d26977"/>
 <path d="M-8-7q1 10 12 8 4-2 6-8-5-2-7 2-3-3-6 0 2 4 5 3" fill="none" stroke="#792844" stroke-width="1.6" stroke-linecap="round"/>
 <path d="M-14 4q6 8 13 8m8-1 6-4" fill="none" stroke="#df8190" stroke-width="1.25" opacity=".65"/></g>'''
def line(points,stroke,sw,op=1):
 return '<polyline points="'+' '.join(f'{x:.2f},{y:.2f}' for x,y in points)+f'" fill="none" stroke="{stroke}" stroke-width="{sw}" opacity="{op}" stroke-linejoin="round" stroke-linecap="round"/>'
a('''<svg xmlns="http://www.w3.org/2000/svg" width="1240" height="780" viewBox="0 0 1240 780">
<defs>
 <radialGradient id="sky" cx="47%" cy="35%" r="62%"><stop stop-color="#b1a3b8"/><stop offset=".23" stop-color="#6f647c"/><stop offset=".62" stop-color="#343644"/><stop offset="1" stop-color="#1b2029"/></radialGradient>
 <radialGradient id="fog"><stop stop-color="#e6c6d1" stop-opacity=".42"/><stop offset=".49" stop-color="#ceb7c8" stop-opacity=".18"/><stop offset="1" stop-color="#beacbb" stop-opacity="0"/></radialGradient>
 <linearGradient id="earth" x2="0%" y2="100%"><stop stop-color="#45424a"/><stop offset="1" stop-color="#181c25"/></linearGradient>
 <linearGradient id="wood" x2="75%" y2="100%"><stop stop-color="#34333b"/><stop offset=".53" stop-color="#262733"/><stop offset="1" stop-color="#141923"/></linearGradient>
 <linearGradient id="clock" x1="13%" y1="0%" x2="80%" y2="100%"><stop stop-color="#f0c797"/><stop offset=".45" stop-color="#ad776a"/><stop offset="1" stop-color="#5a394a"/></linearGradient>
 <radialGradient id="dial"><stop stop-color="#f3d9b4"/><stop offset=".82" stop-color="#d0a788"/><stop offset="1" stop-color="#b28377"/></radialGradient>
 <radialGradient id="shade" cx="52%" cy="54%" r="66%"><stop offset=".42" stop-color="#261d2b" stop-opacity="0"/><stop offset="1" stop-color="#111620" stop-opacity=".58"/></radialGradient>
</defs>
<rect width="1240" height="780" fill="url(#sky)"/>
<path d="M0 347Q218 301 410 358T771 344Q982 271 1240 317V780H0Z" fill="url(#earth)"/>
''')
# Layers of distant trunks converge around the clearing behind the tea table.
for depth in range(3):
 for n in range(50):
  x=rng.uniform(-105,1340); y=rng.uniform(218,374)
  xx=x+rng.uniform(-85,86); thick=rng.uniform(2,7+depth*4)
  c=['#696675','#444650','#343641'][depth]
  a(f'<path d="M{x-thick:.1f} {y:.1f} Q{x+17:.1f} {y-86:.1f} {xx:.1f} -12l{thick*.50:.1f} 0Q{x+24:.1f} {y-84:.1f} {x+thick:.1f} {y:.1f}Z" fill="{c}" opacity="{.20+depth*.10}"/>')
  if n%2==0:
   a(f'<path d="M{x+3:.1f} {y-74:.1f}q-19-48 {rng.uniform(-91,51):.1f} -91" fill="none" stroke="{c}" stroke-width="{thick*.4:.1f}" opacity=".28"/>')
a(oval(545,297,330,149,'url(#fog)',.95)); a(oval(824,303,300,109,'url(#fog)',.75))
# Project every checker tile through the same virtual camera as the seating area.
# A narrow path approaches from the left; a neat paving pad is set under the table.
for z in range(26,-8,-1):
 for x in range(-9,9):
  if not (-6<=x<=-3 or (-3<=z<=2 and -4<=x<=4)): continue
  pp=tile(x,z)
  alpha=(.78 if (x+z)%2==0 else .86)*max(.23,1-z*.026)
  c='#a991a0' if (x+z)%2==0 else '#302532'
  a(shp(pp,c,alpha,'#73606f',.7))
for z in [4,9,14,20]: 
 cx,cy=p((-4.55,.09,z)); a(oval(cx,cy,160-z*4.3,25-z*.68,'url(#fog)',.67))
# Trellises: the same opening traced at successive depths; organically decorated.
for z in [23,17,12,8]:
 x0=-4.5; rad=1.65; base=2.27
 path=[p((x0-rad,0,z))]
 path += [p((x0+rad*cos(pi-i*pi/55),base+rad*.86*sin(pi-i*pi/55),z)) for i in range(56)]
 path += [p((x0+rad,0,z))]
 m=1-z*.026
 a(line(path,'#312731',max(2,10*m),.87))
 a(line([(x+3*m,y-1) for x,y in path],'#997969',max(.7,1.7*m),.64))
 for k,(x,y) in enumerate(path[::2]):
  s=m*rng.uniform(.36,1.05)
  a(leaf(x+rng.uniform(-9,9)*m,y+4,s,rng.uniform(0,359),['#3d4441','#4c454b','#2d3838','#645254'][k%4],.92))
  if k%4==0:a(rose(x+rng.uniform(-10,10)*m,y+rng.uniform(-9,4)*m,s*.52,k*39,.85))
# Receding clock dials with an engraved winding line in the first dial.
def clock(cx,cy,scale,rot=0,op=1):
 ss=[f'<g transform="translate({cx:.1f} {cy:.1f}) rotate({rot}) scale({scale:.3f})" opacity="{op}">',
 '<path d="M-13-70Q-24-87-3-87 5-101 15-83q17 4 5 13M-18 71q18 19 39-2M-58-34q-24 13-13 34-12 12 6 36m123-70q24 13 13 34 12 12-6 36" fill="none" stroke="#b48b7a" stroke-width="3"/>',
 '<ellipse rx="65" ry="74" fill="#382737" stroke="#52384b" stroke-width="4"/><ellipse rx="62" ry="69" fill="url(#clock)" stroke="#d3a68a" stroke-width="2"/><ellipse rx="52" ry="59" fill="url(#dial)" stroke="#745062" stroke-width="1.7"/><ellipse rx="47" ry="53" fill="none" stroke="#8a6671" stroke-width="1" opacity=".65"/>']
 for i,num in enumerate(['XII','I','II','III','IV','V','VI','VII','VIII','IX','X','XI']):
  t=i*pi/6-pi/2; x=38*cos(t); y=45*sin(t)
  ss.append(f'<text x="{x:.1f}" y="{y+3:.1f}" text-anchor="middle" fill="#452f42" font-family="DejaVu Serif" font-size="9" font-weight="bold">{num}</text>')
 for i in range(60):
  t=i*pi/30; x,y=48*cos(t),54*sin(t); q=2.5 if i%5==0 else 1.15
  ss.append(f'<path d="M{x:.1f} {y:.1f}l{-q*cos(t):.1f} {-q*sin(t):.1f}" stroke="#6f505d" stroke-width=".75"/>')
 winding=[]
 for i in range(113):
  u=i/112;r=32*(1-u)**1.17; t=2*pi*2.35*u+pi*.37;winding.append((r*cos(t),r*sin(t)*1.06))
 ss += [line(winding,'#a25562',1.22,.47),'<path d="M0 4 0-37M-3 2 23 13" fill="none" stroke="#573445" stroke-width="2.8" stroke-linecap="round"/><circle r="3.3" fill="#8f445e" stroke="#e0b59b"/><path d="M-48-28q10-22 31-31m-34 40 2-6" fill="none" stroke="#ffe0ad" stroke-width="2" opacity=".62"/></g>']
 a(''.join(ss))
for z,x,s,r,o in [(22,-2.62,.26,7,.40),(16,-2.36,.40,10,.64),(10,-2.1,.64,9,.80)]:
 cx,cy=p((x,2.1,z));clock(cx,cy,s,r,o)
clock(995,360,1.23,11,.96)
# Massive framing trunks and silhouettes away from the table and type.
a('''<path d="M0 0h239q-78 57-111 144-33 86-47 192-21 134-27 279L0 675Z" fill="url(#wood)"/>
<path d="M0 0h105q-25 168-25 230 20-74 60-108L211 69q-77 108-109 209-32 99-33 268L0 642Z" fill="#151a25"/>
<path d="M1240 0h-185q78 93 98 181-19-28-76-47 67 59 75 172 14 140 7 256l81 65Z" fill="url(#wood)"/>
<path d="M1240 0h-70q28 122 42 254-23 125-24 299l52 84Z" fill="#181c26"/>
<g fill="none" stroke="#75616d" stroke-opacity=".43" stroke-width="2"><path d="M22 591q6-166 35-303T148 72m-85 254Q80 199 126 151M112 157q44-45 89-62M1174 30q38 83 44 187t-13 314m-33-227q-16-98-60-150"/></g>
<path d="M0 753v-148q67-79 166-48 38-41 67-22 43-38 117 18-73-9-147 47-57 43-87 180H0ZM1240 780h-111q-42-78-119-116-24-36-103-61 87-10 132 9 44-47 109-35l92-23Z" fill="#1e252b"/>
''')
# Tangled organic foliage with limited accents; fixed seed, no runtime randomness.
pal=['#263039','#343e41','#404845','#515151','#47414b','#66605c','#293139']
clusters=[(58,156,111,131,105),(128,87,172,78,106),(327,26,131,49,60),(1126,89,145,98,95),(1197,217,101,156,91),(96,598,126,69,67),(1149,565,111,67,86),(211,509,99,36,49),(1023,490,93,42,38)]
for cx,cy,rx,ry,count in clusters:
 for j in range(count):
  t=rng.random()*tau; rr=sqrt(rng.random()); x=cx+rx*rr*cos(t);y=cy+ry*rr*sin(t)
  s=rng.uniform(.32,1.34)*(1.12 if cx<175 or cx>1080 else .75)
  if j%14==0:
   a(f'<path d="M{cx:.1f} {cy+42:.1f}q{(x-cx)*.6:.1f} {(y-cy)*.10:.1f} {x-cx:.1f} {y-cy-42:.1f}" fill="none" stroke="#6e575c" stroke-width="1.5" opacity=".38"/>')
  a(leaf(x,y,s,rng.uniform(0,360),rng.choice(pal),rng.uniform(.52,.96)))
  if j%11==0:a(rose(x,y,s*.96,rng.uniform(0,360),.93))
for x,y,s in [(23,111,2.1),(114,186,1.45),(216,52,1.24),(1142,133,1.68),(1201,298,1.62),(58,513,1.85),(107,590,1.36),(1158,480,1.35),(1051,559,.94)]:
 a(rose(x,y,s,rng.uniform(0,360),.94))
def mushroom(x,y,s):
 return f'''<g transform="translate({x} {y}) scale({s})"><ellipse cy="10" rx="29" ry="7" fill="#1a1e29" opacity=".55"/>
 <path d="M-8 9Q-14 1-9-23H9Q16 3 11 9Z" fill="#a88e85" stroke="#53424b" stroke-width="1.7"/>
 <path d="M-38-22q5-23 34-28 29-1 43 20 7 11-2 15-37 14-75-7Z" fill="#923952" stroke="#4b2b3d" stroke-width="2"/>
 <path d="M-35-18q33 11 76-5" fill="none" stroke="#dab8a9" stroke-width="2" opacity=".56"/>
 <circle cx="-16" cy="-29" r="3" fill="#e4b7a8"/><circle cx="-4" cy="-38" r="2" fill="#daa69f"/><circle cx="12" cy="-31" r="3.2" fill="#daa69f"/><circle cx="25" cy="-24" r="2.3" fill="#e4b7a8"/></g>'''
for x,y,s in [(120,650,1.05),(185,630,.53),(1103,624,.8),(1175,650,1.2),(224,503,.42),(917,436,.31)]:
 a(mushroom(x,y,s))
for _ in range(95):
 x=rng.uniform(33,1196); y=rng.uniform(456,779)
 if y<594 and 215<x<983:continue
 a(leaf(x,y,rng.uniform(.075,.29),rng.uniform(0,360),rng.choice(['#a94764','#bd5969','#764057','#a28a8b']),rng.uniform(.31,.82)))
a('<rect width="1240" height="780" fill="url(#shade)"/>')
a('</svg>')
(Path(__file__).resolve().parents[2]/'design'/'tea-room'/'StartupGarden.svg').write_text(''.join(out))
