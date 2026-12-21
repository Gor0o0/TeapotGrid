import QtQuick

// A small 2.5D door. Its leaf is projected from a left hinge rather than
// scaled around its center. The frame and opening stay on the card plane.
Canvas {
    id: door
    objectName: "projectPortalDoor"
    required property bool night
    required property point center
    required property rect bounds
    required property real portalWidth
    required property real portalHeight
    required property real open
    required property real presence
    required property bool unmaking
    required property var corridor
    property real corridorTick: corridor.clock
    onCorridorTickChanged: if (visible && open > .025) requestPaint()
    required property real phase
    required property real impulse
    readonly property real density: Math.min(1, 680 / Math.max(1,parent.width))
    width: Math.max(1,Math.ceil(parent.width*density))
    height: Math.max(1,Math.ceil(parent.height*density))
    scale: 1/density
    transformOrigin: Item.TopLeft
    visible: presence > .002
    onVisibleChanged: if (visible) requestPaint()
    onCenterChanged: if (visible) requestPaint()
    onBoundsChanged: if (visible) requestPaint()
    onPresenceChanged: requestPaint()
    onOpenChanged: if (visible) requestPaint()
    onPhaseChanged: if (visible) requestPaint()
    onImpulseChanged: if (visible) requestPaint()
    onUnmakingChanged: if (visible) requestPaint()
    function smooth(from,to,v) {
        const t=Math.max(0,Math.min(1,(v-from)/(to-from)))
        return t*t*(3-2*t)
    }
    readonly property real contourProgress: unmaking ? smooth(.015,.66,presence) : smooth(.012,.77,presence)
    readonly property real material: smooth(.24,.89,presence)
    onCanvasSizeChanged: if (visible) requestPaint()

    onPaint: {
        const c=getContext("2d"), cw=width, ch=height
        c.reset(); c.clearRect(0,0,cw,ch)
        if (!visible || portalWidth<2 || portalHeight<2) return
        const pw=portalWidth*density, ph=portalHeight*density
        const vibration = impulse * Math.sin((1-impulse)*18) * Math.min(7,portalWidth*.045)
        const cx=(center.x+vibration)*density, cy=(center.y+vibration*.32)*density
        const left=cx-pw/2, top=cy-ph/2, base=cy+ph/2
        const weight=Math.max(.65,pw*.011)
        const solid=material
        const mint=smooth(.14,.83,presence)
        const x0=bounds.x*density, y0=bounds.y*density, bw=bounds.width*density, bh=bounds.height*density
        const safe=Math.min(bw,bh)*.019
        const radius=Math.min(bw,bh)*.037
        c.beginPath()
        c.moveTo(x0+radius,y0+safe);c.lineTo(x0+bw-radius,y0+safe)
        c.quadraticCurveTo(x0+bw-safe,y0+safe,x0+bw-safe,y0+radius)
        c.lineTo(x0+bw-safe,y0+bh-radius)
        c.quadraticCurveTo(x0+bw-safe,y0+bh-safe,x0+bw-radius,y0+bh-safe)
        c.lineTo(x0+radius,y0+bh-safe)
        c.quadraticCurveTo(x0+safe,y0+bh-safe,x0+safe,y0+bh-radius)
        c.lineTo(x0+safe,y0+radius)
        c.quadraticCurveTo(x0+safe,y0+safe,x0+radius,y0+safe)
        c.closePath();c.clip()
        // A narrow gilt line sketches the casing before the door solidifies.
        const inset=weight*5.4
        const L=left-inset, R=left+pw+inset, T=top-inset, B=base+inset
        const chisel=Math.min(pw,ph)*.05
        const perimeter=(B-T)+pw+2*inset
        function trace(side, t) {
            const ex=side<0 ? L : R, sx=ex-side*chisel
            const point=[[cx,T],[sx,T],[ex,T+chisel],[ex,B-chisel],[sx,B],[cx,B]]
            let remaining=perimeter*t
            c.beginPath();c.moveTo(cx,T)
            for(let i=1;i<point.length;++i) {
                const a=point[i-1], b=point[i], dx=b[0]-a[0], dy=b[1]-a[1]
                const span=Math.sqrt(dx*dx+dy*dy)
                if(remaining<=span){
                    const f=Math.max(0,remaining/Math.max(.001,span))
                    const x=a[0]+dx*f,y=a[1]+dy*f
                    c.lineTo(x,y);return [x,y]
                }
                c.lineTo(b[0],b[1]);remaining-=span
            }
            return point[point.length-1]
        }
        // Seat the doorway in the printed card instead of floating above it.
        const shadow=c.createRadialGradient(cx,cy+ph*.25,pw*.19,cx,cy+ph*.2,ph*.69)
        shadow.addColorStop(0,night?"#b8261936":"#66865a70")
        shadow.addColorStop(1,"#00261936")
        c.globalAlpha=presence*.60
        c.fillStyle=shadow;c.fillRect(x0,y0,bw,bh)
        c.save()
        const spill=(pw/2+inset*2)*mint
        const sweep=(ph+inset*4)*(unmaking ? 1 : .40+.60*mint)
        c.beginPath()
        c.rect(cx-spill,T-inset,spill*2,sweep)
        c.clip()
        function outline(extra, offset) {
            const x=left-extra+(offset || 0),y=top-extra+(offset || 0)*.62
            const w=pw+2*extra,h=ph+2*extra,k=Math.min(pw,ph)*.035+extra*.23
            c.beginPath()
            c.moveTo(x+k,y);c.lineTo(x+w-k,y);c.lineTo(x+w,y+k)
            c.lineTo(x+w,y+h-k);c.lineTo(x+w-k,y+h)
            c.lineTo(x+k,y+h);c.lineTo(x,y+h-k);c.lineTo(x,y+k);c.closePath()
        }
        // Three faces of the casing give the square frame actual depth.
        c.globalAlpha=solid
        outline(weight*5.7,weight*3.1)
        c.fillStyle=night?"#1a1428":"#9c687d";c.fill()
        outline(weight*5.0)
        const frame=c.createLinearGradient(left,top,left+pw,base)
        frame.addColorStop(0,night?"#f2cba8":"#fff7e1")
        frame.addColorStop(.24,night?"#a87682":"#ddad9d")
        frame.addColorStop(.61,night?"#58354e":"#ad7287")
        frame.addColorStop(.81,night?"#bd8796":"#dab0ad")
        frame.addColorStop(1,night?"#e9b08c":"#ffe6ba")
        c.fillStyle=frame;c.fill()
        outline(weight*2.9)
        c.fillStyle=night?"#37203a":"#9c6a80";c.fill()
        c.strokeStyle=night?"#d5a39d":"#f9dfad";c.lineWidth=weight*.76;c.stroke()
        // Warm light spills from the opening only once the leaf starts to turn.
        if (open>.035) {
            const spread=pw*(.59+.68*open)
            const aura=c.createRadialGradient(cx+pw*.18,cy+ph*.14,pw*.08,cx+pw*.18,cy+ph*.14,spread)
            aura.addColorStop(0,night?"#88eb9eae":"#86fff0c8")
            aura.addColorStop(1,"#00dc97a7")
            c.globalAlpha=solid*open*.48
            c.fillStyle=aura;c.fillRect(cx-spread,cy-spread,spread*2,spread*2)
        }
        c.globalAlpha=solid
        outline(0)
        c.save();c.clip()
        c.translate(left,top)
        corridor.paintCorridor(c,pw,ph,0)
        c.restore()
        c.globalAlpha=solid

        const theta=open*1.522, m=Math.cos(theta), k=Math.sin(theta)
        function projected(u,v) {
            const depth=1/(1+u*k*.34)
            return [left+u*pw*m*depth,cy+(v-.5)*ph*depth]
        }
        function line(u,v) { const p=projected(u,v);c.lineTo(p[0],p[1]) }
        function panel(u,v,w,h) {
            const p=projected(u,v)
            c.beginPath();c.moveTo(p[0],p[1]);line(u+w,v);line(u+w,v+h);line(u,v+h);c.closePath()
        }
        // Slanted edge on the shutter sells its thickness as the hinge turns.
        c.beginPath()
        const farTop=projected(1,.018), farFoot=projected(1,.984)
        const thick=Math.max(1,pw*.044*k)
        c.moveTo(farTop[0],farTop[1]);c.lineTo(farTop[0]+thick,farTop[1]-thick*.26)
        c.lineTo(farFoot[0]+thick,farFoot[1]-thick*.32);c.lineTo(farFoot[0],farFoot[1]);c.closePath()
        c.fillStyle=night?"#e0a9a0":"#ffe4b9";c.fill()
        c.beginPath()
        const foot=projected(0,1)
        c.moveTo(foot[0],foot[1])
        line(0,0);line(1,0);line(1,1);c.closePath()
        const wood=c.createLinearGradient(left,top,left+Math.max(1,pw*m),base)
        wood.addColorStop(0,night?"#563557":"#f3d9d4")
        wood.addColorStop(.53,night?"#3f2a4b":"#d9b3bf")
        wood.addColorStop(1,night?"#281d3a":"#ac778c")
        c.fillStyle=wood;c.fill()
        c.strokeStyle=night?"#dfaa99":"#f7dbad";c.lineWidth=Math.max(.7,weight*1.1);c.stroke()
        if (m>.1) {
            c.globalAlpha=solid*(.38+.35*m)
            for (const v of [.15,.57]) {
                panel(.14,v,.69,v===.15 ? .35 : .27)
                c.fillStyle=night?"#5c3a62":"#d4a9b9";c.fill()
                c.strokeStyle=night?"#b57995":"#f4d0ca";c.lineWidth=Math.max(.7,weight*.64);c.stroke()
            }
            c.beginPath()
            const crest=projected(.49,.245)
            c.moveTo(crest[0],crest[1]);line(.57,.317);line(.49,.395);line(.41,.317);c.closePath()
            c.strokeStyle=night?"#e7b5b3":"#fff5d9";c.stroke()
            const handle=projected(.86,.52)
            c.globalAlpha=solid
            c.beginPath();c.arc(handle[0],handle[1],Math.max(.7,pw*.025*m+weight*.18),0,Math.PI*2)
            c.fillStyle=night?"#ffd7a3":"#f8d591";c.fill()
        }
        c.globalAlpha=solid
        outline(weight*.6)
        c.strokeStyle=night?"#e1ae9d":"#f7dbad";c.lineWidth=weight
        c.stroke()
        c.beginPath();c.moveTo(left-weight*4,base+weight*1.6)
        c.lineTo(left+pw+weight*4,base+weight*1.6)
        c.lineWidth=weight*1.7;c.stroke()
        if (impulse>.03) {
            c.globalAlpha=solid*impulse*.69
            c.strokeStyle=night?"#ffeac4":"#fff8df"
            c.lineWidth=Math.max(.7,weight*.8)
            for(let i=0;i<5;i++){
                const v=i/4, dx=pw*(.04+v*.11), dy=ph*(.035+v*.10)
                const y=top+ph*(.13+i*.18)
                c.beginPath();c.moveTo(left+pw+dx*impulse,y-dy*.48)
                c.lineTo(left+pw+dx*(1.6+impulse),y+dy*.36);c.stroke()
            }
        }
        c.restore()
        const gleam=(1-solid)*smooth(.005,unmaking ? .20 : .35,presence)
        if (gleam>.02) {
            for(const sign of [-1,1]) {
                const tip=trace(sign,contourProgress)
                c.lineJoin="round";c.lineCap="round"
                c.globalAlpha=gleam*.25;c.lineWidth=weight*4.9
                c.strokeStyle=night?"#eeafc7":"#e6a864";c.stroke()
                c.globalAlpha=gleam*.93;c.lineWidth=Math.max(.8,weight*1.04)
                c.strokeStyle=night?"#ffe6b4":"#fff8d8";c.stroke()
                c.globalAlpha=gleam
                c.fillStyle="#fff0bd";c.beginPath()
                c.arc(tip[0],tip[1],Math.max(.8,weight*1.02),0,Math.PI*2);c.fill()
                for(let i=0;i<5;i++){
                    const d=(i+1)*weight*(unmaking ? 1.65 : 1.13)
                    const x=tip[0]+sign*d, y=tip[1]+(i%2===0 ? -1 : 1)*d*.39
                    c.globalAlpha=gleam*(.51-i*.075)
                    c.fillRect(x,y,Math.max(.55,weight*.83),Math.max(.55,weight*.83))
                }
            }
        }
        c.globalAlpha=1

    }
}
