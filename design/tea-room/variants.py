"""Generate two independent startup palettes from the projected rose garden.

Use raster.py to turn each output into a WebP; the app needs no Python tooling.
"""
import re
from pathlib import Path
src=Path(__file__).with_name("StartupGarden.svg").read_text()
dst=Path(__file__).resolve().parents[2]/"qml"

def swap(src, palette):
    return re.sub(r"#[\da-fA-F]{6}\b", lambda m: "#"+palette.get(m[0][1:].lower(), m[0][1:]), src)

day = dict(pair.split(':') for pair in '''
b1a3b8:fff3cc 6f647c:e5d2ac 343644:9ea58b 1b2029:68796e
e6c6d1:fff8cf ceb7c8:fff1d2 beacbb:fae4bf 45424a:8f9b72 181c25:52634d
34333b:62715b 262733:566452 141923:283b33 261d2b:9d694f 111620:493e37
696675:bea989 444650:adb090 343641:7a967b 151a25:374738 181c26:415442
a991a0:e0c7a2 302532:746879 73606f:9e8778 312731:536751 997969:ba806a
263039:344d39 343e41:536f46 404845:658152 515151:768856 47414b:6f7a58
66605c:829063 293139:49634a 3d4441:5e7951 4c454b:74885c 2d3838:456448
645254:879460 6e575c:805c62 75616d:97715f 1e252b:4f694b
351927:613448 6d203e:91384f b14561:c95e74 d26977:e69997
923952:af5360 4b2b3d:764753 a88e85:c5a58b
382737:67554c 52384b:a37368 5a394a:856055 8f445e:994453
'''.split())
night = dict(pair.split(':') for pair in '''
b1a3b8:98bed7 6f647c:506782 343644:262d52 1b2029:151b3a
e6c6d1:b5daf2 ceb7c8:a39cde beacbb:8580bd 45424a:393c5d 181c25:15182e
34333b:232c54 262733:1f2342 141923:121733 261d2b:191a37 111620:0a0d26
696675:5c6e94 444650:434872 343641:303954 151a25:111730 181c26:182041
a991a0:9589c0 302532:29273d 73606f:655b94 312731:29253c 997969:9b7aaa
263039:253448 343e41:384058 404845:46516a 515151:515272 47414b:4d4666
66605c:627195 293139:263650 3d4441:374962 4c454b:4d4870 2d3838:303e54
645254:685176 6e575c:76678a 75616d:6b6487 1e252b:1f2845
351927:422744 6d203e:682a59 b14561:b54b86 d26977:e194ba
923952:98618d 4b2b3d:57344c a88e85:b39cb9
f0c797:c6c8ff ad776a:9784b7 5a394a:695197 f3d9b4:e0d5f3
d0a788:ad9bbc b28377:9f84aa d3a68a:bda8dd ffe0ad:e6deff
'''.split())
def make(src,pal,when):
    s=swap(src,pal)
    if when=="Day":
        atmosphere='''<defs><radialGradient id="variantGlow"><stop stop-color="#fff5be" stop-opacity=".68"/><stop offset="1" stop-color="#fff5be" stop-opacity="0"/></radialGradient>
        <linearGradient id="sunRay" x2="95%" y2="100%"><stop stop-color="#fff5ba" stop-opacity=".29"/><stop offset=".76" stop-color="#fff1bc" stop-opacity="0"/></linearGradient></defs>
        <ellipse cx="227" cy="106" rx="283" ry="229" fill="url(#variantGlow)"/>
        <path d="M75 0h46l625 479-145 34ZM170 0h43l510 410-80 68ZM271 0h28l445 326-48 61Z" fill="url(#sunRay)"/>'''
    else:
        atmosphere='''<defs><radialGradient id="variantGlow"><stop stop-color="#afc7f7" stop-opacity=".52"/><stop offset=".70" stop-color="#a3a6e5" stop-opacity=".09"/><stop offset="1" stop-color="#a3a6e5" stop-opacity="0"/></radialGradient></defs>
        <ellipse cx="1003" cy="113" rx="164" ry="140" fill="url(#variantGlow)"/>
        <path d="M1013 77a25 25 0 1 0 23 38 26 26 0 0 1-23-38Z" fill="#e4dcf0" opacity=".8"/>
        <g fill="#e6d9fc" opacity=".65"><circle cx="927" cy="88" r="1.25"/><circle cx="1109" cy="66" r="1.25"/><circle cx="978" cy="47" r="1.8"/><circle cx="1087" cy="117" r="1.2"/><path d="M1056 74l2 5 5 2-5 2-2 5-2-5-5-2 5-2Z"/></g>'''
    marker='<rect width="1240" height="780" fill="url(#shade)"/>'
    return s.replace(marker,atmosphere+marker)
for variant,pal in [('Day',day),('Night',night)]:
    Path(__file__).with_name("Garden"+variant+".svg").write_text(make(src,pal,variant))
    palette = dict(pair.split(':') for pair in (
        'dfae89:bc815d 8f616c:9e6d79 c89180:d9a17f 815669:9c6871 42263a:8d5764 2a192e:52364c 432739:925c65 291a2f:583849' if variant=='Day'
        else 'dfae89:b8b9e8 8f616c:62618b c89180:a399d0 815669:705c9b 42263a:34335a 2a192e:1c2041 432739:383559 291a2f:222440 f0c796:d5d2f3 a97172:8f7ebb e7b38b:c1afe5 875465:795d9b fff0d6:ebe4fb dcaa96:c2add7'
    ).split())
    for name in ['StartupSkipFrame','StartupDialFrame','StartupDialTrack']:
        file=dst/(name+'.svg')
        (dst/(name+variant+'.svg')).write_text(swap(file.read_text(),palette))

# Moonlight affects the objects painted into the scene, not imported artwork
# or project exports. Keep warm highlights on porcelain but cool the cloth.
from colorsys import rgb_to_hls, hls_to_rgb
def moonlit(m, table):
    k=m[0][1:]
    rgb=[int(k[i:i+2],16)/255 for i in (0,2,4)]
    h,l,s=rgb_to_hls(*rgb)
    red = (h<.04 or h>.89) and s>.34 and l<.63 and not table
    target=.69 if table else .79
    lum=max(.11,min(target,.11+.70*l))
    angle=.92 if red else (.67 if table else .73)
    sat=.25+.11*s if table else (.42 if red else .17+.14*s)
    return '#'+''.join(f'{round(x*255):02x}' for x in hls_to_rgb(angle,lum,sat))
for name in ['StartupTable','StartupLinen','StartupSaucer','StartupCup','StartupCake','StartupSpoon','Porcelain']:
    file=dst/(name+'.svg')
    text=re.sub(r'#[\da-fA-F]{6}\b',lambda m:moonlit(m,name in ('StartupTable','StartupLinen')),file.read_text())
    (dst/(name+'Night.svg')).write_text(text)
