from persp import *
import os
os.chdir(Path(__file__).resolve().parents[2] / "qml")
svg='<svg xmlns="http://www.w3.org/2000/svg" width="1240" height="780" viewBox="0 0 1240 780">'
defs='''<defs>
<linearGradient id="back" x2="0%" y2="100%"><stop stop-color="#251a34"/><stop offset="1" stop-color="#683b54"/></linearGradient>
<linearGradient id="left" x2="80%" y2="82%"><stop stop-color="#392039"/><stop offset="1" stop-color="#683c57"/></linearGradient>
<linearGradient id="floor" x2="0%" y2="100%"><stop stop-color="#614055"/><stop offset="1" stop-color="#2a192e"/></linearGradient>
<linearGradient id="night" x2="0%" y2="100%"><stop stop-color="#332c58"/><stop offset=".62" stop-color="#6c537b"/><stop offset="1" stop-color="#b2728e"/></linearGradient>
<linearGradient id="wood" x2="78%" y2="60%"><stop stop-color="#9a5967"/><stop offset=".6" stop-color="#774751"/><stop offset="1" stop-color="#583149"/></linearGradient>
<linearGradient id="linen" x1="20%" y1="0%" x2="80%" y2="100%"><stop stop-color="#f8d5be"/><stop offset=".6" stop-color="#ffe4ce"/><stop offset="1" stop-color="#dd9aa4"/></linearGradient>
<radialGradient id="halo"><stop stop-color="#ffd9a1" stop-opacity=".48"/><stop offset=".45" stop-color="#f8a277" stop-opacity=".20"/><stop offset="1" stop-color="#f8a277" stop-opacity="0"/></radialGradient>
</defs>'''
def fmt(v):return f'{v:.1f}'
def poly(points,fill='none',stroke='none',sw=1,opacity=1,close=True):
 pts=[p(t) for t in points]
 coords=' '.join(','.join(map(fmt,t)) for t in pts)
 return f'<{"polygon" if close else "polyline"} points="{coords}" fill="{fill}" stroke="{stroke}" stroke-width="{sw}" stroke-linejoin="round" stroke-linecap="round" opacity="{opacity}"/>'
def ell(pos,rx,ry,fill,op=1):
 x,y=p(pos)
 return f'<ellipse cx="{fmt(x)}" cy="{fmt(y)}" rx="{rx}" ry="{ry}" fill="{fill}" opacity="{op}"/>'
def emit(name,data):Path(name).write_text(svg+defs+''.join(data)+'</svg>\n')
def bounds(x1,x2,z1,z2,y):return [(x1,y,z1),(x2,y,z1),(x2,y,z2),(x1,y,z2)]
def rings(x1,x2,z1,z2,y,r):
 out=[]
 for cx,cz,a in [(x2-r,z2-r,0),(x1+r,z2-r,90),(x1+r,z1+r,180),(x2-r,z1+r,270)]:
  for k in range(7):
   t=radians(a+k*15);out.append((cx+r*cos(t),y,cz+r*sin(t)))
 return out
room=['<rect width="1240" height="780" fill="#301e32"/>']
def l(s,y):return (-7,y,s)
def b(s,y):return (s,y,8)
for g,x1,x2,color in [(l,-18,8,'url(#left)'),(b,-7,15,'url(#back)')]:
 room.append(poly([g(x1,0),g(x2,0),g(x2,12),g(x1,12)],color) if g==b else poly([g(-7,0),g(x2,0),g(x2,12),g(-7,12)],color))
 x1=max(-7,x1)
 room.append(poly([g(x1,.1),g(x2,.1),g(x2,1.35),g(x1,1.35)],'#432741'))
 for y,w,op in [(0.12,2,.56),(.26,1,.43),(1.32,2,.64),(1.43,1,.50),(5.15,1.4,.4),(5.29,1,.35)]:
  room.append(poly([g(x1,y),g(x2,y)],'none','#ca8791',w,op,False))
 for j in range(ceil(x1),floor(x2)):
  a=j+.13;c=j+.90
  room.append(poly([g(a,.43),g(c,.43),g(c,1.15),g(a,1.15)],'#492b44','#ae7582',1,.47))
# Floor, rendered from the identical horizon and wall meeting lines
room.append(poly(bounds(-7,14,-7.2,8,0),'url(#floor)'))
for xx in range(-7,14):
 for zz in range(-7,8):
  room.append(poly(bounds(xx,xx+1,zz,zz+1,0),['#b27886','#241929'][(xx+zz)%2],'#ad7988',.6,.19 if (xx+zz)%2==0 else .39))
def arc(g,c,half,y0,shoulder,cap):
 return [g(c-half,y0),g(c+half,y0)]+[g(c+half*cos(i*pi/40),shoulder+cap*sin(i*pi/40)) for i in range(41)]
def window(g,c,half,y0,sh,cap,moon=False):
 room.append(poly(arc(g,c,half+.15,y0-.11,sh+.025,cap+.13),'#342137','#ac7584',1.8))
 room.append(poly(arc(g,c,half,y0,sh,cap),'url(#night)','#c48b93',1.4))
 if moon: 
  room.append(ell(g(c-half*.35,sh-.28),29,29,'url(#halo)',.74))
  room.append(ell(g(c-half*.35,sh-.28),10,10,'#f1cbad'))
 for i,t in enumerate([(-.64,.42),(.18,.71),(.68,.24),(.48,1.36),(-.28,1.49),(-.43,.97)]):
  room.append(ell(g(c+t[0]*half,y0+t[1]),1.2 if i%2 else 1.65,1.2 if i%2 else 1.65,'#efc5ae',.7))
 h=half-.022
 for dy,col in [(0.,'#775574'),(-.22,'#4e395d'),(-.52,'#392b4a')]:
  data=[g(c-h,y0),g(c+h,y0),g(c+h,y0+1.12+dy)]
  data += [g(c+h-2*h*i/48, y0+1.11+dy+.23*sin(i*pi/28)+.10*sin(i*pi/9)) for i in range(1,49)]
  room.append(poly(data,col))
 for s in [-.48,0,.48]:
  room.append(poly([g(c+s*half,y0),g(c+s*half,sh+cap*sqrt(1-s*s))],'none','#312440',2.6,.88,False))
 room.append(poly([g(c-half,y0+.77),g(c+half,y0+.77)],'none','#312440',2.4,.84,False))
 room.append(poly([g(c-half-.12,y0-.11),g(c+half+.12,y0-.11)],'none','#c18987',3,.63,False))
def pillar(g,s):
 room.append(poly([g(s-.098,.17),g(s+.10,.17),g(s+.10,4.9),g(s-.098,4.9)],'#53314f','#bb7d89',1,.89))
 for y in [.21,.30,4.67,4.76,4.90]:
  room.append(poly([g(s-.16,y),g(s+.16,y)],'none','#ca9293',2,.66,False))
window(l,-2.36,1.21,.86,3.55,1.12,True)
window(l,.75,1.02,1.01,3.35,.93)
window(l,3.54,.91,1.17,3.24,.82)
window(l,6.12,.84,1.22,3.11,.76)
for t in [-.86,2.24,4.96,7.26]:pillar(l,t)
window(b,-4.75,1.27,1.05,3.09,.98)
window(b,2.20,1.49,.89,3.03,1.05,True)
window(b,6.23,1.45,.89,3.03,1.05)
for t in [-6.4,-3.15,.42,4.16,8.17]:pillar(b,t)
# Outlining a recessed middle arch gives depth without borrowing the Author screen artwork.
room.append(poly(arc(b,-1.34,1.19,.25,3.08,.97),'#462841','#ac6a7f',1.7))
room.append(poly(arc(b,-1.34,.99,.31,3.03,.82),'#412740','#cd8b86',1,.58))
room.append(poly(arc(b,-1.34,.86,.37,2.96,.68),'#5a3550','#955b74',1.0))
room.append(poly([b(-1.34,.39),b(-1.34,3.56)],'none','#a46c81',1.2,.65,False))
def lamp(g,s,y):
 room.append(ell(g(s,y+.04),89,82,'url(#halo)',.78))
 room.append(poly([g(s-.17,y-.23),g(s+.17,y-.23),g(s+.10,y-.35),g(s-.10,y-.35)],'#b88672','#653c55',1.1))
 room.append(poly([g(s-.046,y-.22),g(s+.046,y-.22),g(s+.046,y+.04),g(s-.046,y+.04)],'#e9b397','#8a5669',.85))
 room.append(poly([g(s,y+.28),g(s-.058,y+.13),g(s-.036,y+.055),g(s+.043,y+.07),g(s+.058,y+.15)],'#ffdc9e'))
 room.append(poly([g(s,y-.34),g(s,y-.53)],'none','#bb806f',2,.82,False))
lamp(l,-.83,2.56);lamp(l,4.92,2.45);lamp(b,.44,2.63);lamp(b,4.16,2.43)
# Ambient warm light on the far-side floor.
for xx,zz,r in [(-4.4,5.9,112),(2.0,6.7,125),(-5.3,-1.2,156)]:
 room.append(ell((xx,0.01,zz),r,17,'url(#halo)',.37))
# Camera-independent decorative vignettes are SVG color already, not geometric lines.
room.append('<rect width="1240" height="780" fill="#1e1528" opacity=".09"/>')
emit('StartupRoom.svg',room)

table=[]
def chair(x,z):
 col='#6d4058'
 # Chair backs are parallel to long side of the table.
 shape=[(x-.52,.46,z),(x+.52,.46,z),(x+.52,1.48,z)]
 shape += [(x+.52*cos(i*pi/30),1.48+.38*sin(i*pi/30),z) for i in range(31)]
 table.append(poly(shape,col,'#51263d',2.15))
 inner=[(x-.41,.58,z-.012),(x+.41,.58,z-.012)]+[(x+.41*cos(i*pi/26),1.48+.26*sin(i*pi/26),z-.012) for i in range(27)]
 table.append(poly(inner,'#875065','#bb827e',1.2))
 for k in [-.35,.35]:
  table.append(poly([(x+k,.63,z),(x+k,.03,z)],'none','#5a3349',5,1,False))
table.append(ell((.11,.015,-.15),378,52,'#201327',.47))
chair(-1.74,2.52);chair(1.11,2.52)
for x,z in [(-3.21,1.38),(-3.21,-1.38),(3.21,1.38),(3.21,-1.38)]:
 h=.13
 table.append(poly([(x-h,1.16,z-h),(x+h,1.16,z-h),(x+.09,.02,z-h),(x-.09,.02,z-h)],'#512c45','#43233c',1.4))
 table.append(poly([(x+h,1.16,z-h),(x+h,1.16,z+h),(x+.09,.02,z+.09),(x+.09,.02,z-.09)],'#371e35','#43233c',1.35))
hi=rings(-3.55,3.55,-1.70,1.70,1.20,.32)
lo=[(x,1.01,z) for x,y,z in hi]
table.append(poly(lo,'#4f2c42','#341b32',2.3))
for i in range(len(hi)):
 j=(i+1)%len(hi)
 table.append(poly([lo[i],lo[j],hi[j],hi[i]],'#63374b','#63374b',1.1))
table.append(poly(hi,'url(#wood)','#4c2940',2.5))
table.append(poly(rings(-3.46,3.46,-1.61,1.61,1.203,.26),'none','#dfaa89',1.5,.75))
# Fine wood seams are drawn in the top plane instead of horizontal on-screen.
for z in [-1.23,-.88,-.53,.1,.6,1.13]:
 table.append(poly([(-3.35,1.205,z),(3.38,1.205,z)],'none','#cf8c83',1,.21,False))
emit('StartupTable.svg',table)
# Runner, including the overhang down the near side.
cloth=[]
a,bx=-2.95,2.99; far,near=1.36,-1.69; yy=1.22
cloth.append(poly([(a,yy,near),(bx,yy,near),(bx-.07,.77,near-.17),(a+.07,.77,near-.17)],'#cb8994','#824858',1.75))
for k in range(13):
 x=a+(bx-a)*k/12
 cloth.append(poly([(x,1.19,near-.02),(x,.82,near-.16)],'none','#f8c3b9',1,.51,False))
cloth.append(poly(bounds(a,bx,near,far,yy),'url(#linen)','#b57877',1.65))
for i in range(13):
 for j in range(7):
  if (i+j)%2: continue
  x=a+.10+(bx-a-.20)*i/13; z=near+.11+(far-near-.22)*j/7
  dx=(bx-a-.20)/13; dz=(far-near-.22)/7
  cloth.append(poly(bounds(x,x+dx,z,z+dz,yy+.004),'#a73862','none',1,.16))
cloth.append(poly(bounds(a+.10,bx-.10,near+.11,far-.11,yy+.01),'none','#ac5870',1,.81))
cloth.append(poly(bounds(a+.17,bx-.17,near+.17,far-.17,yy+.012),'none','#fff4e5',1,.86))
emit('StartupLinen.svg',cloth)

for id,v in [('teapot',(-2.01,1.225,.4)),('cup',(.04,1.225,-.65)),('cake',(2.02,1.225,.63)),('spoon',(1.32,1.225,-1.19))]:
 print(id,p(v),dot(sub(v,C),F))
