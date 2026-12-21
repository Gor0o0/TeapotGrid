import QtQuick

// A cross-window gust with streaks, paper fragments, and short scene recoil.
// The scene swaps only at the peak, when the gust covers every corner.
FocusScope {
    id: gust
    objectName: "windProjectTransition"
    property bool held: false
    property bool pageReady: false
    property bool returning: false
    property bool libraryVisible: true
    property rect targetCard: Qt.rect(0,0,1,1)
    property real travel: 0
    readonly property bool waitingForPage: held && settle.running && !pageReady
    property real particleClock: 0
    NumberAnimation on particleClock {
        running: gust.held
        from: 0; to: 1; duration: 1860; loops: Animation.Infinite
    }
    property int coveredFrames: 0
    readonly property real lift: held ? Math.sin(Math.PI * travel) : 0
    readonly property int direction: returning ? -1 : 1
    readonly property real cameraZoom: 1 + .058 * lift
    readonly property real cameraX: width * ((1-cameraZoom)/2 + direction * .022 * lift)
    readonly property real cameraY: height * ((1-cameraZoom)/2 - direction * .014 * lift)
    signal swapPage()
    signal finished()

    z: 710
    visible: held
    enabled: held
    clip: true
    Keys.onPressed: event => { event.accepted = true }
    Keys.onReleased: event => { event.accepted = true }

    function start(toLibrary, card) {
        if (held) return
        returning = !!toLibrary
        if(card) targetCard = card
        coveredFrames = 0
        particleClock = 0
        travel = 0
        held = true
        forceActiveFocus(Qt.OtherFocusReason)
        rush.start()
    }
    NumberAnimation {
        id: rush
        target: gust; property: "travel"
        to: .5; duration: 216; easing.type: Easing.InQuad
        onFinished: {
            gust.swapPage()
            settle.start()
        }
    }
    Timer {
        id: settle
        interval: 16; repeat: true
        onTriggered: {
            if (!gust.pageReady || ++gust.coveredFrames < 2) return
            stop()
            clearing.start()
        }
    }
    NumberAnimation {
        id: clearing
        target: gust; property: "travel"
        to: 1; duration: 254; easing.type: Easing.OutQuad
        onFinished: {
            gust.held = false
            gust.finished()
        }
    }
    Canvas {
        id: ribbons
        objectName: "windDetailsCanvas"
        antialiasing: true
        readonly property real density: Math.min(1,640/Math.max(1,gust.width))
        width: Math.max(1,Math.ceil(gust.width*density))
        height: Math.max(1,Math.ceil(gust.height*density))
        scale: 1/density
        transformOrigin: Item.TopLeft
        property real p: gust.travel
        property real clock: gust.particleClock
        onClockChanged: if (visible) requestPaint()
        onPChanged: if (visible) requestPaint()
        onVisibleChanged: if (visible) requestPaint()
        onCanvasSizeChanged: if (visible) requestPaint()
        function fold(t, phase) {
            return Math.sin(t*7.9+phase)*.054 + Math.sin(t*21-phase*1.7)*.026
        }
        function smooth(from,to,value) {
            const t=Math.max(0,Math.min(1,(value-from)/(to-from)))
            return t*t*(3-2*t)
        }
        function drift(a, turns, time, offset) {
            const cycle=time*Math.PI*2
            const surge=.052*Math.sin(cycle*2+offset)
                      + .016*Math.sin(cycle*3-offset*.8)
            const f=a+turns*time+surge
            return -.34+1.73*(f-Math.floor(f))
        }
        // Coherent eddies bend neighbouring paths together, while each small
        // fragment also flutters on its own phase. Both reset off-screen.
        function current(x, lane, time, offset) {
            const wave=time*Math.PI*2
            const shear=.071*Math.sin(x*5.7-wave*2+lane*6.8)
            const gust=.076*Math.sin(x*8.6+lane*6.1+wave)
            const flutter=.021*Math.sin(x*19.4+wave*3+offset)
            const cellA=.15*Math.exp(-12*(x-.35)*(x-.35))
                              *Math.sin((lane-.37)*10-wave*2.0)
            const cellB=.10*Math.exp(-18*(x-.76)*(x-.76))
                              *Math.sin((lane-.68)*12+wave*2.0)
            return lane+.115*(.50-x)+shear+gust+flutter+cellA+cellB
        }
        onPaint: {
            const c=getContext("2d"), w=width, h=height
            c.reset();c.clearRect(0,0,w,h)
            if (!visible || p<=0 || p>=1) return
            if (gust.returning) { c.translate(w,h); c.scale(-1,-1) }
            const pad=w*.43+h*.30
            const length=w+2*pad
            const tip=-pad+2*length*p
            const tail=tip-length
            const strength=Math.sin(Math.PI*p)
            const phase=p*9
            const orbit=clock*Math.PI*2

            function boundary(edge,t,offset) {
                return edge+(t-.5)*h*.77+w*fold(t,phase+offset)
            }
            function ribbon(front,back,phaseShift,backPhase) {
                c.beginPath()
                for(let j=0;j<=32;j++){
                    const t=j/32,x=boundary(front,t,phaseShift)
                    if(j===0)c.moveTo(x,t*h)
                    else c.lineTo(x,t*h)
                }
                for(let j=32;j>=0;j--){
                    const t=j/32
                    c.lineTo(boundary(back,t,backPhase===undefined ? phaseShift+.62 : backPhase),t*h)
                }
                c.closePath()
            }
            ribbon(tip+w*.09,tail-w*.061,.9)
            c.fillStyle=win.night?"#58486085":"#587c7299"
            c.globalAlpha=strength*.48;c.fill()
            ribbon(tip+w*.041,tail-w*.024,.3)
            c.fillStyle=win.night?"#686481":"#9c91c4"
            c.globalAlpha=strength*.72;c.fill()
            ribbon(tip,tail,0)
            const sheet=c.createLinearGradient(tail,h*.71,tip,h*.15)
            if(win.night){
                sheet.addColorStop(0,"#211e35")
                sheet.addColorStop(.21,"#383954")
                sheet.addColorStop(.52,"#575773")
                sheet.addColorStop(.80,"#677b8c")
                sheet.addColorStop(1,"#8998a9")
            }else{
                // Only the trailing half gets lighter as the editor is revealed.
                // The leading edge and the continuous loading screen stay intact.
                const clearTone=smooth(.56,.88,p)
                function paperLight(r,g,b,dr,dg,db) {
                    return Qt.rgba((r+dr*clearTone)/255,(g+dg*clearTone)/255,
                                   (b+db*clearTone)/255,1)
                }
                sheet.addColorStop(0,paperLight(40,36,62,47,37,48))
                sheet.addColorStop(.21,paperLight(86,87,124,39,26,28))
                sheet.addColorStop(.52,paperLight(141,136,175,18,14,12))
                sheet.addColorStop(.80,"#a4b8c5")
                sheet.addColorStop(1,"#e1e4ec")
            }
            c.fillStyle=sheet
            // Feather both edges spatially; the core stays fully opaque
            // exactly where the original transition swaps the two pages.
            const fringe=w*.101
            for(let i=0;i<5;i++){
                const k=i/5, next=(i+1)/5
                c.globalAlpha=smooth(0,1,(k+next)/2)
                ribbon(tip-k*fringe,tip-next*fringe,0,0)
                // Use the same wave on both boundaries of a narrow band.
                c.fill()
                ribbon(tail+next*fringe,tail+k*fringe,.62,.62)
                c.fill()
            }
            c.globalAlpha=1
            ribbon(tip-fringe,tail+fringe,0)
            c.fill()

            const envelope=smooth(0,.13,Math.sqrt(p))*(1-smooth(.79,1,p))
            c.lineCap="round"
            for(let i=0;i<78;i++){
                const fine=i>=64
                const seed=(i*.61803398875+.19)%1
                const row=fine ? .09+((i*19)%53)*.0155 : ((i*23)%67+.5)/67
                const offset=i*2.399963
                const turns=i%7<2 ? 3 : i%3===0 ? 2 : 1
                const age=(.050+((i*7)%17)*.0046)/(turns+.65)
                const hx=drift(seed,turns,clock,offset)
                const tx=drift(seed,turns,clock-age,offset)
                // Never connect a mark across the off-screen wrap seam.
                if (hx<-.06 || tx>1.06 || hx<tx) continue
                const m1=clock-age*.67, m2=clock-age*.32
                const ax=drift(seed,turns,m1,offset)
                const bx=drift(seed,turns,m2,offset)
                if (ax<tx || bx<ax || hx<bx) continue
                const ty=current(tx,row,clock-age,offset)*h
                const hy=current(hx,row,clock,offset)*h
                const ay=current(ax,row,m1,offset)*h
                const by=current(bx,row,m2,offset)*h
                const pulse=.47+.53*Math.pow(.5+.5*Math.sin(i*.72+orbit*2),2)
                const pale=win.night
                    ? (i%4===0 ? "#c4ab93" : i%2 ? "#c4bbd9" : "#93bebc")
                    : (i%4===0 ? "#fff0bc" : i%2 ? "#f5eefe" : "#b9f1e7")
                const solid=!win.night && i%5===0 ? "#846486" : pale
                if(i%3===0) {
                    const feather=c.createLinearGradient(tx*w,ty,hx*w,hy)
                    feather.addColorStop(0,"transparent")
                    feather.addColorStop(.51,solid)
                    feather.addColorStop(1,"transparent")
                    c.strokeStyle=feather
                } else c.strokeStyle=solid
                c.globalAlpha=envelope*pulse*(.24+(i%5)*.084)*(win.night ? .77 : 1)*(fine ? .71 : 1)
                c.lineWidth=(.52+(i%6)*.23)*(fine ? .77 : 1)
                c.beginPath()
                c.moveTo(tx*w,ty)
                c.bezierCurveTo(ax*w,ay,bx*w,by,hx*w,hy)
                c.stroke()
            }

            // Short, widely spaced curls ride the faster pockets of the gust.
            for(let i=0;i<12;i++){
                const fine=i>=9
                const offset=i*2.399963
                const seed=(i*.6823278+.24)%1
                const lane=.15+((i*7)%11)*.065
                const x=drift(seed,1+(i%2),clock,offset)
                if(x<-.06 || x>1.09) continue
                const y=current(x,lane,clock,offset)
                const turn=orbit*2+offset
                const sign=i%2 ? 1 : -1
                const radius=w*(.014+(i%4)*.0055)*(.82+.18*Math.sin(turn))*(fine ? .76 : 1)
                c.save()
                c.translate(x*w,y*h)
                c.rotate(.28*Math.sin(turn+1)-.37)
                c.scale(1.7,sign*.77)
                c.beginPath()
                c.arc(0,0,radius,.55,2.95+(Math.sin(turn)+1)*.52)
                c.lineWidth=.65+(i%3)*.15
                c.strokeStyle=win.night ? "#b9b1d5" : (i%2 ? "#a77899" : "#eee6f8")
                c.globalAlpha=envelope*(.115+.20*Math.pow(.5+.5*Math.sin(turn),2))*(fine ? .76 : 1)
                c.stroke()
                c.restore()
            }

            for(let i=0;i<39;i++){
                const fine=i>=32
                const seed=(i*.7548776662+.47)%1
                const row=fine ? .095+((i*7)%29)*.028 : ((i*11)%33+1)/34
                const offset=i*2.17
                const x=drift(seed,i%4===0?2:1,clock,offset)
                const y=current(x,row,clock,offset)
                const size=w*(.0038+(i%5)*.00315)*(fine ? .64 : 1)
                const turn=orbit*(i%3+1)+i*2.1
                const flip=Math.cos(turn)
                c.save();c.translate(x*w,y*h)
                c.rotate(-.43 + Math.sin(orbit*2+i)*.91+.25*Math.sin(orbit*3+offset))
                c.beginPath();c.moveTo(-size*.59,-size*.49*flip)
                c.lineTo(size*.62,-size*.61*flip);c.lineTo(size*.51,size*.44*flip)
                c.lineTo(-size*.48,size*.53*flip);c.closePath()
                c.globalAlpha=envelope*(.22+(i%4)*.15)*(win.night ? .82 : 1)*(fine ? .73 : 1)
                c.fillStyle=win.night
                    ? (i%5===0 ? "#bb947f" : i%3===0 ? "#9f88aa" : "#c2bfd0")
                    : (i%5===0 ? "#edbe96" : i%3===0 ? "#bfa2dc" : "#fbf5ec")
                c.fill()
                c.beginPath();c.moveTo(-size*.38,0);c.lineTo(size*.35,-size*.11*flip)
                c.strokeStyle=win.night ? "#846486" : "#987891"
                c.lineWidth=.53;c.stroke();c.restore()
            }
        }
    }
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
        onWheel: event => event.accepted = true
    }
}
