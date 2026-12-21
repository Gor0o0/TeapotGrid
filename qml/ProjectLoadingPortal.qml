import QtQuick

// A corridor beyond the door. Everything converges at the same vanishing point
// as the camera. The loop stays alive until the next view is visibly uncovered.
Item {
    id: portal
    objectName: "projectLoadingPortal"
    property real gate: 0
    property bool night: false
    property bool returning: false
    property real clock: 0
    property real opening: 0
    property bool animating: false
    readonly property real departureBoost: forwardAdvance(opening)
    visible: gate > .003
    opacity: gate
    NumberAnimation on clock {
        running: portal.animating
        from: 0; to: 1; duration: 3280; loops: Animation.Infinite
    }

    Canvas {
        id: corridor
        readonly property real density: Math.min(1, 540/Math.max(1,portal.width), 360/Math.max(1,portal.height))
        width: Math.max(1, Math.ceil(portal.width*density))
        height: Math.max(1, Math.ceil(portal.height*density))
        scale: 1/density
        transformOrigin: Item.TopLeft
        property real phase: portal.clock
        property bool night: portal.night
        onPhaseChanged: if (visible) requestPaint()
        onNightChanged: if (visible) requestPaint()
        onVisibleChanged: if (visible) requestPaint()
        onCanvasSizeChanged: if (visible) requestPaint()

        property real opening: portal.opening
        onOpeningChanged: if (visible) requestPaint()
        onPaint: {
            const c=getContext("2d")
            c.reset()
            c.clearRect(0,0,width,height)
            portal.paintCorridor(c,width,height,opening)
        }
    }
    function segment(c, x1, y1, x2, y2) {
        c.beginPath()
        c.moveTo(x1, y1)
        c.lineTo(x2, y2)
        c.stroke()
    }
    function panel(c, x, y, cut) {
        c.beginPath()
        c.moveTo(-x+cut, -y); c.lineTo(x-cut, -y)
        c.lineTo(x, -y+cut); c.lineTo(x, y-cut)
        c.lineTo(x-cut, y); c.lineTo(-x+cut, y)
        c.lineTo(-x, y-cut); c.lineTo(-x, -y+cut)
        c.closePath()
    }
    function diamond(c, x, y, size, stretch) {
        c.beginPath()
        c.moveTo(x-size, y); c.lineTo(x, y-size*stretch)
        c.lineTo(x+size, y); c.lineTo(x, y+size*stretch)
        c.closePath()
        c.fill()
    }
    function path(c, points) {
        c.beginPath()
        c.moveTo(points[0],points[1])
        for(let i=2;i<points.length;i+=2) c.lineTo(points[i],points[i+1])
        c.closePath()
    }
    function mote(c,shape,length) {
        if (shape===0) {
            path(c,[0,-length*.77,length*.44,-length*.33,length*.48,length*.54,
                    -length*.21,length*.76,-length*.51,length*.10])
        } else if (shape===1) {
            c.beginPath()
            c.moveTo(0,length*.60)
            c.bezierCurveTo(-length*.77,length*.09,-length*.61,-length*.53,0,-length*.19)
            c.bezierCurveTo(length*.61,-length*.53,length*.77,length*.09,0,length*.60)
            c.closePath()
        } else if (shape===2) {
            path(c,[0,-length*.67,length*.16,-length*.15,length*.59,0,
                    length*.16,length*.15,0,length*.67,-length*.16,length*.15,
                    -length*.59,0,-length*.16,-length*.15])
        } else {
            path(c,[0,-length*.68,length*.38,0,0,length*.68,-length*.38,0])
        }
    }
    function smooth(from,to,value) {
        const t=Math.max(0,Math.min(1,(value-from)/(to-from)))
        return t*t*(3-2*t)
    }
    function glimmer(c,x,y,rx,ry,color,strength) {
        if (strength<.01 || rx<1 || ry<1) return
        c.save();c.translate(x,y);c.scale(1,ry/rx)
        const halo=c.createRadialGradient(0,0,0,0,0,rx)
        halo.addColorStop(0,color)
        halo.addColorStop(.28,color)
        halo.addColorStop(1,"transparent")
        c.fillStyle=halo;c.globalAlpha=strength
        c.fillRect(-rx,-rx,rx*2,rx*2)
        c.restore()
    }
    function rimGleam(c,x,y,cut,progress,fade,z) {
        const ribbon=Math.max(4,x*.54)
        const edge=-x-ribbon+(2*x+ribbon*2)*progress
        const feather=c.createLinearGradient(edge-ribbon,0,edge+ribbon,0)
        feather.addColorStop(0,"transparent")
        feather.addColorStop(.52,night?"#ffc3dc":"#fff7dd")
        feather.addColorStop(1,"transparent")
        panel(c,x,y,cut)
        c.strokeStyle=feather
        c.lineWidth=.62+z*8
        c.globalAlpha=fade*.35
        c.stroke()
        c.lineWidth=.45+z*1.6
        c.globalAlpha=fade*.93
        c.stroke()
        c.strokeStyle=night?"#f6b6d2":"#fff4d5"
        c.globalAlpha=fade*.19
        const left=Math.max(-x*.81,edge-ribbon)
        const right=Math.min(x*.81,edge+ribbon)
        if (right>left) segment(c,left,y*.86,right,y*.86)
    }
    function forwardAdvance(reveal) {
        // During loading reveal is zero. Once ready, the visual depth gains
        // speed continuously and peaks during the existing final reveal.
        if (returning) return 0
        const t=Math.max(0,Math.min(1,reveal))
        return .18*t + 3.05*Math.pow(t,2.7) + .80*Math.pow(t,7)
    }
    // Also called with a clipped, local context inside the physical doorway.
    function paintCorridor(c, w, h, opening) {
        const cx=w*.5, cy=h*.5
        const advance=opening>0 ? departureBoost : 0
        const drift=(returning ? 1-clock : clock)*2 + advance
        c.save()
        const wash=c.createRadialGradient(cx,cy,0,cx,cy,Math.hypot(w,h)*.54)
        wash.addColorStop(0,night?"#9b668c":"#fff9ec")
        wash.addColorStop(.14,night?"#634065":"#f9dfc5")
        wash.addColorStop(.43,night?"#362746":"#d5a5a9")
        wash.addColorStop(1,night?"#1c1730":"#a8758e")
        c.fillStyle=wash
        c.fillRect(0,0,w,h)
        if (!night) {
            const daylight=c.createLinearGradient(w*.18,0,w*.71,h*.86)
            daylight.addColorStop(0,"#00fff4de")
            daylight.addColorStop(.31,"#38fff4de")
            daylight.addColorStop(.49,"#59fff7e6")
            daylight.addColorStop(.74,"#00fff4de")
            c.fillStyle=daylight
            c.fillRect(0,0,w,h)
        }
        if (opening > .002) {
            // Clear a soft window onto the destination from the center out.
            // Keep the migrating frame strokes above it.
            const diagonal=Math.hypot(w,h)*.51
            const hole=c.createRadialGradient(cx,cy,0,cx,cy,diagonal)
            const edge=Math.min(.99,opening*1.17)
            hole.addColorStop(0,Qt.rgba(0,0,0,Math.min(1,opening*5)))
            hole.addColorStop(Math.max(.001,edge-.16),Qt.rgba(0,0,0,Math.min(1,opening*5)))
            hole.addColorStop(Math.max(.002,edge), "transparent")
            c.globalCompositeOperation="destination-out"
            c.fillStyle=hole
            c.fillRect(0,0,w,h)
            c.globalCompositeOperation="source-over"
        }
        c.translate(cx,cy)
        const expansion=1 + opening*.94 + advance*.079
        c.scale(expansion,expansion)
        const tick=Math.PI*drift
        const entryLight=smooth(.03,.52,gate)*(1-smooth(.52,.98,gate))
        const exitLight=smooth(.025,.25,opening)*(1-smooth(.38,.93,opening))
        const intensity=Math.max(entryLight,exitLight*.72)
        // The highlight moves across depth, rather than flashing the whole screen.
        const sweep=opening>.01 ? .94-opening*.88 : .10+gate*.78
        glimmer(c,Math.sin(tick)*w*.16,0,w*.71,h*.46,
                night?"#c676bd":"#ffdfb6",.09+intensity*.15)
        for(let side of [-1,1]){
            // Wall planes and narrow continuous coves establish the long perspective.
            const wall=c.createLinearGradient(0,0,side*w*.67,h*.15)
            wall.addColorStop(0,night?"#00b592c4":"#00fffaf0")
            wall.addColorStop(.58,night?"#755992":"#bc8aa5")
            wall.addColorStop(1,night?"#2d294f":"#ae819f")
            c.fillStyle=wall
            c.globalAlpha=(night?.37:.36)*(1-opening)
            path(c,[0,0,side*w*.64,-h*.67,side*w*.64,h*.51])
            c.fill()

            const window=c.createLinearGradient(0,0,side*w*.67,0)
            window.addColorStop(0,"#00fff8f1")
            window.addColorStop(.52,night?"#e2afca":"#fff7e2")
            window.addColorStop(1,"#00fff8f1")
            c.fillStyle=window
            const rise=Math.sin(tick+side)*h*.047
            c.globalAlpha=(night?.18:.20)*(1-opening)
            path(c,[0,0,side*w*.66,-h*.37+rise,side*w*.66,-h*.17+rise])
            c.fill()
            c.globalAlpha=(night?.18:.19)*(1-opening)
            path(c,[0,0,side*w*.64,h*.25+rise*.56,side*w*.64,h*.34+rise*.56])
            c.fill()

            c.strokeStyle=night?"#d4adcb":"#fff4d6"
            for(let i=0;i<3;i++){
                c.globalAlpha=(.11-i*.022)*(1-opening)
                c.lineWidth=.6+i*.24
                segment(c,0,0,side*w*.66,(.22-i*.17)*h)
            }
        }
        // Reflected floor light is broad and fades toward the foreground.
        const floorLight=c.createLinearGradient(0,h*.035,0,h*.65)
        floorLight.addColorStop(0,"#00fff4dd")
        floorLight.addColorStop(.40,night?"#cc9dc3":"#fff5d5")
        floorLight.addColorStop(1,"#00fff4dd")
        c.fillStyle=floorLight
        for(let i=0;i<4;i++){
            const leash=(i-1.5)*w*.17+Math.sin(tick+i*.77)*w*.055
            const beam=w*(.033+i%2*.017)
            c.globalAlpha=(.075+i%2*.048)*(1-opening)
            path(c,[leash*.11,h*.037,leash-beam,h*.61,leash+beam,h*.61])
            c.fill()
        }


        // Sparse checkerboard on the floor, divided into perspective slices.
        for(let row=8;row>=0;row--){
            const t=((row+drift)%9+9)%9/9
            const a=Math.pow(t,3)*1.45, b=Math.pow(t+.080,3)*1.45
            for(let col=-5;col<5;col++){
                if((col+row+9)%2) continue
                const x0=col*w*.13, x1=x0+w*.13
                c.fillStyle=night?"#9b627e":"#89536f"
                c.globalAlpha=(night?.15:.19)*(1-opening)*Math.min(1,t*5,(1-t)*12)
                c.beginPath()
                c.moveTo(x0*a,h*.52*a);c.lineTo(x1*a,h*.52*a)
                c.lineTo(x1*b,h*.52*b);c.lineTo(x0*b,h*.52*b)
                c.closePath();c.fill()
            }
        }

        // Nested cut-corner frames rush past the camera instead of revolving in place.
        for(let i=0;i<8;i++){
            const t=((i+drift)%8+8)%8/8
            const z=.032+1.24*t*t*t
            const fade=Math.min(1,t*5,(1-t)*9)*(1-opening*.75)
            const x=w*z*.59, y=h*z*.70, cut=Math.min(x,y)*.20
            panel(c,x,y,cut)
            c.globalAlpha=fade*(night?.12:.16)
            c.strokeStyle=night?"#b17fbc":"#fff4d2"
            c.lineWidth=.85+z*13
            c.stroke()
            c.globalAlpha=fade*(night?.44:.64)
            c.strokeStyle=night ? (i%2?"#edb7ad":"#ffd8a1")
                                : (i%2?"#a87182":"#ffedcd")
            c.lineWidth=.45+z*1.35
            c.stroke()
            // Gilt bevel, wall inlays and a soft reflected foot on the floor.
            panel(c,x*.956,y*.956,cut*.97)
            c.strokeStyle=night?"#c59fc9":"#9d6688"
            c.lineWidth=.54+z*.85
            c.globalAlpha=fade*(night?.30:.23)
            c.stroke()
            const shine=.66+.24*Math.cos(tick+i*.43)
            c.fillStyle=night?"#ffe0bf":"#fff6dc"
            c.globalAlpha=fade*.68*shine
            diamond(c,0,-y,.65+z*3.2,1.35)
            for(let side of [-1,1]) {
                c.strokeStyle=night?"#e2b9dc":"#fff9ec"
                c.lineWidth=.48+z*.71
                c.globalAlpha=fade*.52*shine
                segment(c,side*x*.993,-y*.38,side*x*.993,-y*.15)
                c.globalAlpha=fade*.51*shine
                diamond(c,side*x*.993,-y*.14,.55+z*2.7,1.62)
            }
            const reflected=c.createLinearGradient(-x*.82,0,x*.82,0)
            reflected.addColorStop(0,"transparent")
            reflected.addColorStop(.28,night?"#d2afd6":"#fff5d2")
            reflected.addColorStop(.64,night?"#f1aac4":"#fff9ed")
            reflected.addColorStop(1,"transparent")
            c.strokeStyle=reflected
            c.lineWidth=.72+z*7.6
            c.globalAlpha=fade*.13*shine*(1-opening)
            segment(c,-x*.82,y*.87,x*.82,y*.87)
            c.lineWidth=.42+z*.96
            c.globalAlpha=fade*.46*shine*(1-opening)
            segment(c,-x*.82,y*.87,x*.82,y*.87)
            const run=.5+.5*Math.sin(tick*2+i*.71)
            const pulse=Math.max(0,1-Math.abs(t-sweep)*3.1)
            rimGleam(c,x,y,cut,run,fade*(.22+intensity*.73*pulse),z)
            if (i%2===0 && z>.21) {
                const facet=Math.min(x,y)*.036
                c.fillStyle=night?"#f1c0d0":"#fff4d7"
                c.globalAlpha=fade*(.43+.38*intensity)
                for(let side of [-1,1]){
                    diamond(c,side*(x-cut*.51),-y+cut*.52,facet,1.10)
                }
                glimmer(c,(run-.5)*x*1.38,y*.90,x*.48,Math.max(1,y*.072),
                        night?"#efb1d0":"#fff3d4",fade*(.20+intensity*.28)*shine)
            }
        }

        c.lineCap="round"
        // Independent camera-space positions; only depth changes appreciably.
        // No shared angle or circular orbit, and no discontinuity while visible.
        for(let i=0;i<44;i++){
            const seed=(i*.618034+.19)%1
            const t=(seed+drift*.5)%1
            const depth=.025+1.42*t*t*t
            const slotX=((i*19+5)%47)/46-.50
            const slotY=((i*31+9)%53)/52-.50
            const x=(slotX+.019*Math.sin(tick+i*1.72))*w*1.50*depth
            const y=(slotY+.018*Math.cos(tick+i*.94))*h*1.45*depth
            const size=Math.max(.56,Math.min(w,h)*depth*(.011+i%5*.0065))
            const fade=Math.min(1,t*5,(1-t)*7)*(1-opening*.75)
            if(fade<.025 || Math.abs(x)>.60*w || Math.abs(y)>.60*h) continue
            c.save()
            c.translate(x,y)
            const tilt=.38*Math.sin(tick+i*2.39)+(.74*(i%3)-.74)
            c.rotate(tilt)
            if(i%4===0) c.scale(.44+.56*Math.abs(Math.cos(tick+i)),1)
            mote(c,i%4,size)
            c.fillStyle=night ? (i%3===0?"#dfa5cc":i%3===1?"#b8bae7":"#ffe1b3")
                              : (i%3===0?"#9b5079":i%3===1?"#b58cb4":"#fff5d6")
            c.globalAlpha=fade*(.31+i%5*.103)
            c.fill()
            c.strokeStyle=night?"#f4d5e5":"#fff5e0"
            c.globalAlpha=fade*(.18+i%4*.10)
            c.lineWidth=.44+depth*.62
            if (i%4<2) c.stroke()
            c.restore()
        }
        c.restore()
    }
}
