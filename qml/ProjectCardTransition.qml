import QtQuick

// Move the live library view toward the clicked card, then cross to
// the editor at the deepest point. Reuse the same camera path in reverse.
FocusScope {
    id: crossing
    objectName: "projectCardTransition"
    property bool held: false
    property bool pageReady: false
    property bool returning: false
    property bool crossed: false
    readonly property bool waitingForPage: held && settle.running && !pageReady
    property bool libraryVisible: true
    property real depth: 0
    property real doorFade: 0
    property bool unmaking: false
    property real hinge: 0
    property real shock: 0
    property real speedTrailPhase: 1
    property int coveredFrames: 0
    readonly property rect neutralCard: Qt.rect(.39, .31, .22, .36)
    property rect targetCard: neutralCard
    function smooth(from,to,value) {
        const t=Math.max(0,Math.min(1,(value-from)/(to-from)))
        return t*t*(3-2*t)
    }
    // Screen-space motion stays on the library side of the threshold.
    property real exteriorPhase: 1
    readonly property real exteriorEnergy: !held || !libraryVisible ? 0
        : smooth(.04,returning ? .32 : .28,exteriorPhase)
          * (1-smooth(returning ? .76 : .66,1,exteriorPhase))
          * (1-smooth(.39,.66,depth))
    readonly property real entryMarksEnd: .73
    readonly property real marksEnergy: !held || !libraryVisible ? 0
        : returning ? exteriorEnergy
                    : smooth(.004,.072,depth)*(1-smooth(.53,entryMarksEnd,depth))
    readonly property real lensPush: exteriorEnergy * smooth(.022,.18,depth)
                                     * (returning ? -.043 : .055)
    readonly property real doorOpen: hinge
    readonly property real doorPresence: held && libraryVisible ? doorFade : 0
    readonly property rect projectedCard: Qt.rect(
        cameraX + targetCard.x*width*cameraZoom,
        cameraY + targetCard.y*height*cameraZoom,
        targetCard.width*width*cameraZoom,
        targetCard.height*height*cameraZoom)
    readonly property real doorwayWidth: projectedCard.width *.43
    readonly property real doorwayHeight: Math.min(projectedCard.height*.57, doorwayWidth*1.07)
    readonly property real cameraDepth: .24*depth + .76*smooth(.10,1,depth)
    readonly property real cameraMax: Math.min(15, 1.09 / Math.max(.072,Math.min(targetCard.width*.43,targetCard.height*.53)))
    readonly property real cameraZoom: !held ? 1 : libraryVisible
        ? Math.pow(cameraMax, cameraDepth)*(1+lensPush) : (returning ? 1 - .042 * depth : 1 + .07 * depth)
    readonly property real centerX: (targetCard.x + targetCard.width / 2) * width
    readonly property real centerY: (targetCard.y + targetCard.height / 2) * height
    readonly property real cameraX: !held ? 0 : libraryVisible
        ? (width/2-centerX)*cameraDepth + centerX*(1-cameraZoom) : width*(1-cameraZoom)/2
    readonly property real cameraY: !held ? 0 : libraryVisible
        ? (height/2-centerY)*cameraDepth + centerY*(1-cameraZoom) : height*(1-cameraZoom)/2
    readonly property real visibilityGate: {
        const t=Math.max(0,Math.min(1,(depth - (libraryVisible ? .73 : .13)) / (libraryVisible ? .27 : .87)))
        return t*t*(3-2*t)
    }
    signal swapPage()
    signal finished()

    z: 710
    visible: held || speedTail.running
    enabled: held
    clip: true
    Keys.onPressed: event => { event.accepted = true }
    Keys.onReleased: event => { event.accepted = true }

    function start(toLibrary, card) {
        if (held) return
        exteriorIn.stop(); exteriorOut.stop()
        exteriorPhase = 1
        speedTail.stop()
        speedTrailPhase = 1
        returning = !!toLibrary
        targetCard = card || neutralCard
        crossed = false
        depth = 0
        hinge = returning ? 1 : 0
        shock = 0
        doorFade = returning ? 1 : 0
        unmaking = false
        coveredFrames = 0
        held = true
        forceActiveFocus(Qt.OtherFocusReason)
        if (returning) leaveEditor.start()
        else openDoor.start()
    }
    function coverAndSwap() {
        crossed = true
        swapPage()
        settle.start()
    }
    function finish() {
        held = false
        finished()
    }
    function hit(strength) {
        ringDown.stop()
        shock=strength
        ringDown.start()
    }
    NumberAnimation {
        id: ringDown
        target: crossing; property: "shock"; to: 0
        duration: 205; easing.type: Easing.OutQuad
    }
    NumberAnimation {
        id: exteriorIn
        target: crossing; property: "exteriorPhase"; from: 0; to: 1
        duration: 480
    }
    NumberAnimation {
        id: exteriorOut
        target: crossing; property: "exteriorPhase"; from: 0; to: 1
        duration: 515
    }
    SequentialAnimation {
        id: openDoor
        NumberAnimation {
            target: crossing; property: "doorFade"; to: 1
            duration: 238; easing.type: Easing.InOutSine
        }
        PauseAnimation { duration: 34 }
        NumberAnimation {
            target: crossing; property: "hinge"; to: 1.07
            duration: 95; easing.type: Easing.OutExpo
        }
        ScriptAction { script: { crossing.hit(1); exteriorIn.restart() } }
        NumberAnimation {
            target: crossing; property: "hinge"; to: 1
            duration: 85; easing.type: Easing.OutCubic
        }
        PauseAnimation { duration: 120 }
        NumberAnimation {
            target: crossing; property: "depth"; to: 1
            duration: 325; easing.type: Easing.InQuad
        }
        ScriptAction { script: crossing.coverAndSwap() }
    }
    NumberAnimation {
        id: leaveEditor
        target: crossing; property: "depth"; to: 1
        duration: 245; easing.type: Easing.InQuad
        onFinished: crossing.coverAndSwap()
    }
    Timer {
        id: settle
        interval: 16; repeat: true
        onTriggered: {
            if (!crossing.pageReady || ++crossing.coveredFrames < 2) return
            stop()
            if (crossing.returning) {
                flyBack.start()
                exteriorOut.restart()
            }
            else {
                revealEditor.start()
                speedTail.restart()
            }
        }
    }
    NumberAnimation {
        id: revealEditor
        target: crossing; property: "depth"; to: 0
        duration: 390; easing.type: Easing.InOutSine
        onFinished: crossing.finish()
    }
    NumberAnimation {
        id: speedTail
        target: crossing; property: "speedTrailPhase"; from: 0; to: 1
        duration: 655
    }
    SequentialAnimation {
        id: flyBack
        NumberAnimation {
            target: crossing; property: "depth"; to: 0
            duration: 435; easing.type: Easing.OutCubic
        }
        PauseAnimation { duration: 130 }
        NumberAnimation {
            target: crossing; property: "hinge"; to: 0
            duration: 112; easing.type: Easing.InCubic
        }
        ScriptAction { script: crossing.hit(.81) }
        NumberAnimation {
            target: crossing; property: "hinge"; to: .073
            duration: 54; easing.type: Easing.OutQuad
        }
        NumberAnimation {
            target: crossing; property: "hinge"; to: 0
            duration: 64; easing.type: Easing.InCubic
        }
        ScriptAction { script: crossing.unmaking = true }
        NumberAnimation {
            target: crossing; property: "doorFade"; to: 0
            duration: 215; easing.type: Easing.InOutSine
        }
        ScriptAction { script: crossing.finish() }
    }

    Rectangle {
        objectName: "projectPortalRim"
        readonly property real travel: crossing.depth
        x: crossing.cameraX + crossing.targetCard.x*crossing.width*crossing.cameraZoom
        y: crossing.cameraY + crossing.targetCard.y*crossing.height*crossing.cameraZoom
        width: crossing.targetCard.width*crossing.width*crossing.cameraZoom
        height: crossing.targetCard.height*crossing.height*crossing.cameraZoom
        radius: Math.min(18,7*crossing.cameraZoom)
        visible: crossing.libraryVisible && travel>.015
        opacity: Math.sin(Math.PI*travel)*.64
        color: "transparent"
        border.width: 1.4
        border.color: win.night ? "#e4ae92" : "#b65a73"
    }

    Canvas {
        id: edges
        readonly property real density: Math.min(1, 460 / Math.max(1,crossing.width))
        width: Math.max(1, Math.ceil(crossing.width*density))
        height: Math.max(1, Math.ceil(crossing.height*density))
        scale: 1/density
        transformOrigin: Item.TopLeft
        property real p: crossing.depth
        property bool inLibrary: crossing.libraryVisible
        property real impulse: crossing.shock
        property real exterior: crossing.exteriorPhase
        onExteriorChanged: if (visible) requestPaint()
        property real presence: crossing.doorPresence
        property real hinge: crossing.hinge
        property real clock: 0
        NumberAnimation on clock {
            running: crossing.held
            from: 0; to: 1; duration: 1730; loops: Animation.Infinite
        }
        onClockChanged: if (visible) requestPaint()
        onImpulseChanged: if (visible) requestPaint()
        onPChanged: if (visible) requestPaint()
        onInLibraryChanged: if (visible) requestPaint()
        onVisibleChanged: if (visible) requestPaint()
        onCanvasSizeChanged: if (visible) requestPaint()
        onPaint: {
            const ctx=getContext("2d"), w=width, h=height
            ctx.reset();ctx.clearRect(0,0,w,h)
            const middleX=(inLibrary ? crossing.cameraX+crossing.centerX*crossing.cameraZoom : crossing.width/2)*density
            const middleY=(inLibrary ? crossing.cameraY+crossing.centerY*crossing.cameraZoom : crossing.height/2)*density
            const tone=ctx.createRadialGradient(middleX,middleY,w*.12,middleX,middleY,w*.68)
            tone.addColorStop(0,"#00221831")
            tone.addColorStop(1,win.night ? "#bc130e22" : "#518a5971")
            ctx.fillStyle=tone
            ctx.globalAlpha=Math.sin(Math.PI*p)*.72
            ctx.fillRect(0,0,w,h)
            const doorEnergy = inLibrary
                ? crossing.smooth(.18,.95,presence) * (.36 + .36 * Math.min(1,hinge) + impulse*.32)
                : Math.pow(Math.max(0,Math.sin(Math.PI * p)), .55) * .70
            if (doorEnergy < .015) return
            // Dust converges before the camera moves; the same fragments coast out
            // over the destination instead of vanishing on the scene swap.
            const outwards = !inLibrary ? !crossing.returning : crossing.returning
            const flow = outwards ? clock : 1-clock
            const span = Math.max(22*density, crossing.doorwayWidth*density)
            ctx.lineCap="round"
            for (let i=0;i<26;i++) {
                const t = (i*.618034 + flow) % 1
                const angle=i*2.399963+(1-t)*.24
                const v = t*t
                const r = inLibrary
                    ? Math.min(w*.74,span) * (.39 + v*(1.9 + p*1.6))
                    : w*(.06 + v*.61)
                const x = Math.cos(angle), y = Math.sin(angle)
                const stretch = .65 + Math.min(18,r*.16)*(p+.18) + impulse*5
                const tail = Math.max(0,r + stretch*(outwards ? -1 : 1))
                const fade = Math.min(1,t*6,(1-t)*7)
                const wash = inLibrary && p>.75 ? 1-crossing.smooth(.75,1,p)*.55 : 1
                ctx.globalAlpha = doorEnergy*fade*wash*(.44+(i%5)*.12)
                ctx.lineWidth=i%4===0 ? 1.25 : .72
                ctx.strokeStyle=i%3===0 ? "#ffd59b" : (win.night ? "#d699c6" : "#b05a77")
                ctx.fillStyle=ctx.strokeStyle
                const px=middleX+x*r, py=middleY+y*r*.85
                ctx.beginPath()
                if(i%4===0){
                    const d=1.1 + p*1.35
                    ctx.moveTo(px,py-d*1.4);ctx.lineTo(px+d,py)
                    ctx.lineTo(px,py+d*1.4);ctx.lineTo(px-d,py)
                    ctx.closePath();ctx.fill()
                }else{
                    ctx.moveTo(px,py)
                    ctx.lineTo(middleX+x*tail,middleY+y*tail*.85)
                    ctx.stroke()
                }
            }
        }
    }
    ProjectPortalDoor {
        night: win.night
        center: Qt.point(crossing.cameraX + crossing.centerX*crossing.cameraZoom,
                         crossing.cameraY + crossing.centerY*crossing.cameraZoom)
        bounds: crossing.projectedCard
        portalWidth: crossing.doorwayWidth
        portalHeight: crossing.doorwayHeight
        corridor: loadingPortal
        open: crossing.doorOpen
        presence: crossing.doorPresence
        unmaking: crossing.unmaking
        impulse: crossing.shock
        phase: crossing.depth
    }
    ProjectLoadingPortal {
        id: loadingPortal
        anchors.fill: parent
        night: win.night
        returning: crossing.returning
        animating: crossing.held
        // Entry reveals the editor from the center. Reverse this window when
        // leaving the editor; the corridor then continues inside the door.
        opening: crossing.libraryVisible ? 0
            : 1 - crossing.smooth(.21,.98,crossing.depth)
        gate: crossing.held ? crossing.visibilityGate : 0
    }
    // Decorative only: navigation unlocks when revealEditor finishes, not
    // when the residual motion fades. No event handlers on this canvas.
    Canvas {
        id: speedStreaks
        objectName: "projectSpeedTrail"
        readonly property real density: Math.min(1, 460 / Math.max(1,crossing.width))
        width: Math.max(1, Math.ceil(crossing.width*density))
        height: Math.max(1, Math.ceil(crossing.height*density))
        scale: 1/density
        transformOrigin: Item.TopLeft
        readonly property bool inLibraryFlight: crossing.held && crossing.libraryVisible
        readonly property real phase: inLibraryFlight
            ? (crossing.returning ? .28 + .58*crossing.exteriorPhase
               : .91 - .60*Math.min(1,crossing.depth/crossing.entryMarksEnd))
            : crossing.speedTrailPhase
        // Reverse only the displacement of incoming streaks, not their fade.
        readonly property real travelPhase: inLibraryFlight && !crossing.returning
                                           ? 1.22-phase : phase
        readonly property real libraryStrength: inLibraryFlight ? crossing.marksEnergy : 0
        readonly property point rayOrigin: inLibraryFlight
            ? Qt.point(crossing.projectedCard.x+crossing.projectedCard.width*.5,
                       crossing.projectedCard.y+crossing.projectedCard.height*.5)
            : Qt.point(crossing.width*.5,crossing.height*.5)
        visible: inLibraryFlight ? libraryStrength>.006
                                  : speedTail.running && !crossing.libraryVisible && phase>.23
        onPhaseChanged: if (visible) requestPaint()
        onLibraryStrengthChanged: if (visible) requestPaint()
        onRayOriginChanged: if (visible) requestPaint()
        onVisibleChanged: if (visible) requestPaint()
        onCanvasSizeChanged: if (visible) requestPaint()
        onPaint: {
            const c=getContext("2d"), w=width, h=height
            c.reset()
            c.clearRect(0,0,w,h)
            const a=crossing.smooth(.23,.50,phase)*(1-crossing.smooth(.51,1,phase))
                    * (inLibraryFlight ? libraryStrength : 1)
            if(a<.006) return
            const ox=inLibraryFlight ? rayOrigin.x*density : w*.5
            const oy=inLibraryFlight ? rayOrigin.y*density : h*.5
            c.translate(ox,oy)
            c.lineCap="round"
            for(let i=0;i<20;i++){
                const angle=i*2.399963+(i%3)*.035
                const x=Math.cos(angle)*w, y=Math.sin(angle)*h
                // Keep the rays across the available viewport even if the selected
                // card is in a corner. Their vanishing point never leaves the door.
                const boundaryX = x >= 0 ? (w-ox)/Math.max(x,.001) : ox/Math.max(-x,.001)
                const boundaryY = y >= 0 ? (h-oy)/Math.max(y,.001) : oy/Math.max(-y,.001)
                const reach=inLibraryFlight ? Math.max(.02,Math.min(boundaryX,boundaryY)*1.48) : 1
                const r=.205+(i%6)*.040+travelPhase*(.17+(i%4)*.053)
                const length=(.051+(i%4)*.020)*(1-phase*.71)
                const inner=Math.max(.24,r-length)
                c.beginPath()
                c.moveTo(x*inner*reach,y*inner*reach);c.lineTo(x*r*reach,y*r*reach)
                c.strokeStyle=win.night
                    ? (i%3===0 ? "#ffdfb2" : "#dfaad7")
                    : (i%3===0 ? "#bd778e" : "#7f476b")
                c.globalAlpha=a*(i%3===0 ? .53 : .37)
                c.lineWidth=i%4===0 ? 1.4 : .82
                c.stroke()
            }
        }
    }
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
        onWheel: event => event.accepted = true
    }
}
