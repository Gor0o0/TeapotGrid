import QtQuick

Item {
    id: crossing
    property bool stained: false
    property bool held: false
    property bool targetNight: false
    property bool revealing: false
    property bool settling: false
    property int coveredFrames: 0
    property real progress: 0
    signal change(bool night)
    z: 740
    visible: held
    clip: true

    function start(night, animate) {
        if (held)
            return
        if (!animate) {
            change(night)
            return
        }
        targetNight = night
        revealing = false
        progress = 0
        held = true
        veil.requestPaint()
        cover.start()
    }

    // Render the mirror at a modest resolution and scale it smoothly. Nothing
    // is captured from the page, and the canvas sleeps between transitions.
    Canvas {
        id: veil
        readonly property real ratio: Math.min(1, 736 / Math.max(1, crossing.width))
        width: Math.max(1, Math.ceil(crossing.width * ratio))
        height: Math.max(1, Math.ceil(crossing.height * ratio))
        scale: 1 / ratio
        transformOrigin: Item.TopLeft
        smooth: true
        antialiasing: true

        function edge(ctx, points) {
            ctx.moveTo(points[0], -2)
            for (let i = 1; i < points.length; ++i)
                ctx.lineTo(points[i], -2 + (height + 4) * i / (points.length - 1))
        }

        function mask(ctx, points, rightSide, offset) {
            ctx.beginPath()
            edge(ctx, points.map(x => x + offset))
            ctx.lineTo(rightSide ? width + 2 : -2, height + 2)
            ctx.lineTo(rightSide ? width + 2 : -2, -2)
            ctx.closePath()
        }

        function ribbon(ctx, points, scale, color, sideShift) {
            const count = points.length
            ctx.beginPath()
            for (let i = 0; i < count; ++i) {
                const u = i / (count - 1)
                const x = points[i] + width * sideShift * Math.sin(Math.PI * u) -
                          width * scale * (.19 + .81 * Math.sin(Math.PI * u))
                const y = -2 + (height + 4) * u
                if (i === 0)
                    ctx.moveTo(x, y)
                else
                    ctx.lineTo(x, y)
            }
            for (let i = count - 1; i >= 0; --i) {
                const u = i / (count - 1)
                const x = points[i] + width * sideShift * Math.sin(Math.PI * u) +
                          width * scale * (.24 + .76 * Math.sin(Math.PI * u))
                ctx.lineTo(x, -2 + (height + 4) * u)
            }
            ctx.closePath()
            ctx.fillStyle = color
            ctx.fill()
        }

        // The etching belongs to the moving pane, not to the underlying UI.
        // Every mark samples the same curved edge as the glass.
        function glassPoint(points, y, inset, side) {
            const position = Math.max(0, Math.min(points.length - 1,
                (y + 2) / (height + 4) * (points.length - 1)))
            const a = Math.floor(position)
            const b = Math.min(points.length - 1, a + 1)
            return points[a] + (points[b] - points[a]) * (position - a) - side * width * inset
        }

        function engravedDiamond(ctx, x, y, r) {
            ctx.beginPath()
            ctx.moveTo(x, y - r)
            ctx.quadraticCurveTo(x + r * .19, y - r * .33, x + r * .64, y)
            ctx.quadraticCurveTo(x + r * .19, y + r * .33, x, y + r)
            ctx.quadraticCurveTo(x - r * .19, y + r * .33, x - r * .64, y)
            ctx.quadraticCurveTo(x - r * .19, y - r * .33, x, y - r)
            ctx.closePath()
        }

        function engravedHeart(ctx, x, y, r) {
            ctx.beginPath()
            ctx.moveTo(x, y - r * .17)
            ctx.bezierCurveTo(x - r * .93, y - r * 1.1, x - r * 1.32, y + r * .04,
                              x, y + r * .81)
            ctx.bezierCurveTo(x + r * 1.32, y + r * .04, x + r * .93, y - r * 1.1,
                              x, y - r * .17)
            ctx.closePath()
        }

        function decorate(ctx, points, side, p) {
            const unit = Math.min(width / 736, height / 412)
            const gleam = crossing.targetNight ? "239, 218, 249" : "255, 229, 221"
            const faint = crossing.targetNight ? "200, 173, 226" : "242, 186, 204"
            const light = (a) => "rgba(" + gleam + ", " + a + ")"
            const shade = (a) => "rgba(" + faint + ", " + a + ")"
            const flux = Math.pow(Math.sin(Math.PI * p), .65)
            const chain = ctx.createLinearGradient(0, 0, 0, height)
            chain.addColorStop(0, light(.02))
            chain.addColorStop(.24, light(.22))
            chain.addColorStop(.53, light(.1))
            chain.addColorStop(.77, light(.2))
            chain.addColorStop(1, light(.02))
            ctx.save()
            ctx.globalAlpha = .63 + .37 * flux
            ctx.strokeStyle = chain
            ctx.lineWidth = Math.max(.65, unit * 1.05)
            for (let j = 0; j < 2; ++j) {
                ctx.beginPath()
                for (let i = 0; i <= 38; ++i) {
                    const u = i / 38
                    const y = height * u
                    const twist = Math.sin(u * 11.6 + j * Math.PI) * .007
                    const x = glassPoint(points, y, .069 + twist + j * .0075, side)
                    if (i === 0)
                        ctx.moveTo(x, y)
                    else
                        ctx.lineTo(x, y)
                }
                ctx.stroke()
            }

            // An uneven rhythm of small card-suit engravings and one medallion.
            const stations = [.184, .344, .51, .688, .827]
            for (let i = 0; i < stations.length; ++i) {
                const u = stations[i]
                const y = height * u
                const x = glassPoint(points, y, .081 + (i % 2 ? .016 : 0), side)
                const r = unit * (i === 2 ? 19 : (i % 2 ? 8 : 10))
                const dx = glassPoint(points, y + 3, .081, side) -
                           glassPoint(points, y - 3, .081, side)
                ctx.save()
                ctx.translate(x, y)
                ctx.rotate(-Math.atan2(dx, 6) * .59)
                ctx.strokeStyle = light(i === 2 ? .46 : .34)
                ctx.fillStyle = shade(i === 2 ? .13 : .09)
                ctx.lineWidth = Math.max(.68, unit * 1.12)
                if (i === 1 || i === 3)
                    engravedHeart(ctx, 0, 0, r)
                else
                    engravedDiamond(ctx, 0, 0, r)
                ctx.fill()
                ctx.stroke()
                if (i === 2) {
                    ctx.strokeStyle = light(.55)
                    engravedHeart(ctx, 0, 0, r * .47)
                    ctx.stroke()
                    ctx.strokeStyle = shade(.34)
                    for (let sign = -1; sign <= 1; sign += 2) {
                        ctx.beginPath()
                        ctx.moveTo(0, sign * r * 1.04)
                        ctx.bezierCurveTo(-sign * r * .8, sign * r * 1.23,
                            -sign * r * 1.19, sign * r * .66, -sign * r * .74, sign * r * .49)
                        ctx.stroke()
                    }
                }
                ctx.restore()
            }

            // Brief specular accents, not a dot cloud behind the controls.
            const accents = [[.115,.102,5], [.274,.045,4], [.432,.124,7],
                             [.598,.132,4], [.749,.036,5], [.912,.085,6]]
            for (let i = 0; i < accents.length; ++i) {
                const a = accents[i]
                const y = height * a[0]
                const x = glassPoint(points, y, a[1], side)
                const lobe = Math.max(0, Math.sin(Math.PI * (p + i * .11)))
                ctx.fillStyle = light(.22 + .39 * lobe * lobe)
                engravedDiamond(ctx, x, y, a[2] * unit)
                ctx.fill()
                ctx.beginPath()
                ctx.arc(x - side * 8 * unit, y + 5 * unit, 1.05 * unit, 0, Math.PI * 2)
                ctx.fill()
            }
            ctx.restore()
        }

        // Angled reflections drift along the glass. They follow the exposed
        // edge but never sample or move any actual controls underneath it.
        function silvering(ctx, points, side, p) {
            const night = crossing.targetNight
            const pearl = night ? "218, 210, 255" : "255, 242, 219"
            const colored = night ? "162, 162, 239" : "237, 177, 201"
            const ink = night ? "43, 35, 83" : "112, 62, 99"
            const rgba = (rgb, a) => "rgba(" + rgb + ", " + a + ")"
            const unit = Math.min(width / 736, height / 412)
            const strength = Math.pow(Math.sin(Math.PI * p), .52)
            if (strength < .006) return

            ctx.save()
            ctx.globalAlpha = strength
            const motifs = [
                [.11, .26, .081, .11, .12, .37],
                [.35, .50, .104, .15, .16, .63],
                [.58, .76, .079, .13, .14, .43],
                [.78, .93, .12, .11, .10, .47]
            ]
            for (let i = 0; i < motifs.length; ++i) {
                const [y0, y1, reach, angle, spread, intensity] = motifs[i]
                const scroll = (p - .4) * .17 * (side === 1 ? 1 : -1)
                const top = height * (y0 + scroll), bottom = height * (y1 + scroll)
                const ax = glassPoint(points, top, .016, side)
                const bx = glassPoint(points, (top + bottom) / 2, reach + .085, side)
                const stable = ctx.createLinearGradient(ax, top, bx, top + angle * height)
                stable.addColorStop(0, rgba(pearl, .02))
                stable.addColorStop(.21, rgba(pearl, intensity * .30))
                stable.addColorStop(.36, rgba(pearl, intensity * .41))
                stable.addColorStop(.39, rgba(colored, intensity * .27))
                stable.addColorStop(.53, rgba(ink, intensity * .22))
                stable.addColorStop(.80, rgba(colored, intensity * .09))
                stable.addColorStop(1, rgba(colored, 0))
                const dx = side * width
                ctx.beginPath()
                ctx.moveTo(ax + dx * .06, top)
                ctx.quadraticCurveTo(ax - dx * (reach * .64), top + height * .026,
                                     bx, top + height * angle)
                ctx.quadraticCurveTo(bx - dx * .037, top + height * spread,
                                     bx - dx * .065, bottom)
                ctx.quadraticCurveTo(ax - dx * (reach * .66), bottom - height * .036,
                                     ax + dx * .04, top + height * .052)
                ctx.closePath()
                ctx.fillStyle = stable
                ctx.fill()
            }

            // Offset rim for glass thickness, then a few short moving catches
            // of light. Broken highlights read as a curved edge, not a neon line.
            const rim = ctx.createLinearGradient(0, 0, 0, height)
            const stops = [[0,0],[.12,.15],[.24,.55],[.38,.16],[.52,.38],
                           [.63,.11],[.76,.46],[.87,.17],[1,0]]
            for (let i = 0; i < stops.length; ++i)
                rim.addColorStop(stops[i][0], rgba(pearl, stops[i][1]))
            ctx.beginPath()
            edge(ctx, points.map(x => x - side * width * .022))
            ctx.strokeStyle = rim
            ctx.lineWidth = Math.max(.8, unit * 1.65)
            ctx.stroke()

            for (let j = 0; j < 3; ++j) {
                const center = [.24, .51, .78][j] + (p - .5) * .16 * side
                const y = height * center
                const length = height * [.072, .102, .058][j]
                const glow = ctx.createLinearGradient(0, y - length, 0, y + length)
                glow.addColorStop(0, rgba(pearl, 0))
                glow.addColorStop(.40, rgba(colored, .58))
                glow.addColorStop(.52, rgba(pearl, .90))
                glow.addColorStop(1, rgba(pearl, 0))
                ctx.beginPath()
                for (let k = 0; k <= 18; ++k) {
                    const py = y - length + length * 2 * k / 18
                    const x = glassPoint(points, py, .024, side)
                    if (k === 0) ctx.moveTo(x, py)
                    else ctx.lineTo(x, py)
                }
                ctx.strokeStyle = glow
                ctx.lineWidth = Math.max(1.05, unit * 2.45)
                ctx.stroke()
                const gx = glassPoint(points, y, .031, side)
                ctx.fillStyle = rgba(pearl, .76)
                engravedDiamond(ctx, gx, y, unit * [9, 12, 7][j])
                ctx.fill()
                ctx.fillStyle = rgba(colored, .55)
                engravedDiamond(ctx, gx - side * unit * 10, y + unit * 8, unit * 3)
                ctx.fill()
            }
            ctx.restore()
        }

        // A single leaded-glass composition pans behind the wave. Its light
        // continues across the opaque palette swap rather than starting over.
        function stainedGlass(ctx, phase) {
            const night = crossing.targetNight
            const scale = Math.max(width / 960, height / 540)
            const centerX = width * .51 + (phase - .5) * width * .10
            const centerY = height * .53 - (phase - .5) * height * .025
            const palette = night
                ? ["126, 111, 149", "110, 97, 135", "143, 125, 160", "121, 106, 142", "145, 130, 163"]
                : ["158, 130, 150", "151, 123, 143", "176, 147, 164", "160, 131, 151", "183, 151, 166"]
            const pearl = night ? "174, 159, 189" : "215, 187, 199"
            const outline = night ? "69, 58, 89" : "110, 83, 107"
            const rgba = (rgb, a) => "rgba(" + rgb + ", " + (a * .62) + ")"
            const light = (x) => Math.exp(-Math.pow((x - (-515 + phase * 1010)) / 230, 2))

            ctx.save()
            ctx.translate(centerX, centerY)
            ctx.scale(scale, scale)
            ctx.lineJoin = "round"

            // Long bowed panes join the corners to the central rosette.
            for (let i = 0; i < 13; ++i) {
                const x = -840 + i * 139
                const y = (i % 3 - 1) * 29
                const c = palette[(i * 3 + 1) % palette.length]
                const glaze = ctx.createLinearGradient(x - 118, -244, x + 172, 283)
                const l = light(x)
                glaze.addColorStop(0, rgba(c, .12 + .10 * l))
                glaze.addColorStop(.42, rgba(c, .32 + .19 * l))
                glaze.addColorStop(.48, rgba(c, .28 + .11 * l))
                glaze.addColorStop(.72, rgba(outline, .19))
                glaze.addColorStop(1, rgba(c, .15 + .07 * l))
                ctx.beginPath()
                ctx.moveTo(x - 250, -410)
                ctx.bezierCurveTo(x + 95, -231, x - 71, y + 29, x + 196, 384)
                ctx.lineTo(x + 345, 384)
                ctx.bezierCurveTo(x + 86, y - 25, x + 236, -200, x - 105, -410)
                ctx.closePath()
                ctx.fillStyle = glaze
                ctx.fill()
                ctx.lineWidth = 2.8
                ctx.strokeStyle = rgba(outline, .39)
                ctx.stroke()
            }

            // Swooping solder lines and smaller petals off to the sides.
            ctx.strokeStyle = rgba(pearl, .21)
            ctx.lineWidth = 1.15
            for (let j = 0; j < 5; ++j) {
                ctx.beginPath()
                ctx.moveTo(-750, -271 + j * 126)
                ctx.bezierCurveTo(-335, -303 + j * 120, -191, 120 - j * 87, 0, 0)
                ctx.bezierCurveTo(228, -200 + j * 98, 420, 230 - j * 120, 713, 205 - j * 117)
                ctx.stroke()
            }

            function blossom(x, y, radius, count, turn, opacity) {
                const lift = light(x)
                ctx.save()
                ctx.translate(x, y)
                ctx.rotate(turn)
                ctx.globalAlpha = opacity
                for (let i = 0; i < count; ++i) {
                    const ray = radius * (i % 2 ? .78 : 1)
                    const tint = palette[(i * 2 + 2) % palette.length]
                    const glaze = ctx.createLinearGradient(-radius * .23, -ray, radius * .21, 12)
                    glaze.addColorStop(0, rgba(pearl, .36 + .20 * lift))
                    glaze.addColorStop(.23, rgba(tint, .69 + .13 * lift))
                    glaze.addColorStop(.61, rgba(tint, .42 + .17 * lift))
                    glaze.addColorStop(1, rgba(outline, .46))
                    ctx.beginPath()
                    ctx.moveTo(0, -ray)
                    ctx.bezierCurveTo(radius * .32, -ray * .90, radius * .32, -ray * .45, 0, -8)
                    ctx.bezierCurveTo(-radius * .32, -ray * .45, -radius * .32, -ray * .90, 0, -ray)
                    ctx.fillStyle = glaze
                    ctx.fill()
                    ctx.strokeStyle = rgba(outline, .56)
                    ctx.lineWidth = Math.max(2, radius * .022)
                    ctx.stroke()
                    ctx.strokeStyle = rgba(pearl, .19 + .27 * lift)
                    ctx.lineWidth = 1.3
                    ctx.beginPath()
                    ctx.moveTo(0, -ray + 5)
                    ctx.quadraticCurveTo(radius * .21, -ray * .73, 2, -ray * .35)
                    ctx.stroke()
                    ctx.rotate(2 * Math.PI / count)
                }
                const jewel = ctx.createRadialGradient(-4, -5, 1, 0, 0, radius * .19)
                jewel.addColorStop(0, rgba(pearl, .56))
                jewel.addColorStop(.37, rgba(palette[4], .68))
                jewel.addColorStop(1, rgba(outline, .70))
                ctx.beginPath()
                ctx.arc(0, 0, radius * .15, 0, Math.PI * 2)
                ctx.fillStyle = jewel
                ctx.fill()
                ctx.strokeStyle = rgba(pearl, .62)
                ctx.lineWidth = 1.35
                ctx.stroke()
                ctx.restore()
            }

            blossom(-347, -179, 152, 8, .36, .63)
            blossom(339, 169, 157, 8, -.19, .68)
            blossom(7, -15, 225, 12, Math.PI / 12, .94)

            // One broad light sweep changes the facets, never flashes white.
            const sx = -780 + phase * 1560
            const gleam = ctx.createLinearGradient(sx - 207, -152, sx + 249, 112)
            gleam.addColorStop(0, rgba(pearl, 0))
            gleam.addColorStop(.37, rgba(pearl, .04))
            gleam.addColorStop(.49, rgba(pearl, .125))
            gleam.addColorStop(.58, rgba(pearl, .08))
            gleam.addColorStop(1, rgba(pearl, 0))
            ctx.fillStyle = gleam
            ctx.fillRect(-width / scale - 20, -height / scale - 20,
                         width / scale * 2 + 40, height / scale * 2 + 40)
            ctx.restore()
        }

        onPaint: {
            const ctx = getContext("2d")
            ctx.clearRect(0, 0, width, height)
            if (!crossing.held)
                return

            const p = crossing.progress
            const reveal = crossing.revealing
            const flip = crossing.targetNight ? 1 : -1
            const points = []
            for (let i = 0; i <= 42; ++i) {
                const u = i / 42
                // The crest changes shape as it crosses, rather than sliding
                // a rigid diagonal across the window.
                const bow = Math.sin(2.84 * u + (reveal ? 1.05 : -.38) + p * 1.9)
                const curl = Math.sin(6.6 * u - 2.4 * p + .85)
                const taper = .48 + .52 * Math.sin(Math.PI * u)
                points.push(width * (-.29 + 1.58 * p + flip *
                            ((.116 * bow + .038 * curl) * taper + .105 * (u - .5))))
            }
            const tone = ctx.createLinearGradient(0, 0, width, height)
            if (crossing.targetNight) {
                tone.addColorStop(0, "#36324c")
                tone.addColorStop(.52, "#625472")
                tone.addColorStop(1, "#403952")
            } else {
                tone.addColorStop(0, "#554460")
                tone.addColorStop(.51, "#92758a")
                tone.addColorStop(1, "#69566f")
            }

            // Overlapping translucent margins feather the glass edge.
            const side = reveal ? -1 : 1
            ctx.fillStyle = tone
            for (let i = 24; i >= 1; --i) {
                const depth = (24 - i) / 23
                ctx.globalAlpha = .012 + .215 * Math.pow(depth, 1.4)
                mask(ctx, points, reveal, side * width * (.087 - .100 * depth))
                ctx.fill()
            }
            ctx.globalAlpha = 1
            mask(ctx, points, reveal, -side * width * .017)
            ctx.fill()
            ctx.save()
            ctx.clip()
            if (crossing.stained)
                stainedGlass(ctx, (p + (reveal ? 1 : 0)) * .5)
            const shimmer = ctx.createLinearGradient(0, 0, 0, height)
            shimmer.addColorStop(0, "rgba(224, 199, 224, 0.02)")
            shimmer.addColorStop(.31, "rgba(224, 199, 224, 0.15)")
            shimmer.addColorStop(.68, "rgba(221, 193, 221, 0.08)")
            shimmer.addColorStop(1, "rgba(221, 193, 221, 0.01)")
            ribbon(ctx, points, .086, shimmer, -side * .079)
            ribbon(ctx, points, .041, shimmer, -side * .043)
            if (crossing.stained)
                silvering(ctx, points, side, p)
            decorate(ctx, points, side, p)
            ctx.restore()
        }
        Connections {
            target: crossing
            function onProgressChanged() { veil.requestPaint() }
            function onRevealingChanged() { veil.requestPaint() }
        }
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
        onWheel: wheel => wheel.accepted = true
    }

    NumberAnimation {
        id: cover
        target: crossing; property: "progress"; from: 0; to: 1
        duration: 355; easing.type: Easing.InOutSine
        onFinished: {
            crossing.coveredFrames = 0
            crossing.settling = true
        }
    }
    // Keep the frame opaque on both sides of the palette commit.
    FrameAnimation {
        running: crossing.settling
        onTriggered: {
            if (++crossing.coveredFrames < 2)
                return
            if (!crossing.revealing) {
                crossing.change(crossing.targetNight)
                crossing.revealing = true
                crossing.progress = 0
                crossing.coveredFrames = 0
            } else {
                crossing.settling = false
                uncover.start()
            }
        }
    }
    NumberAnimation {
        id: uncover
        target: crossing; property: "progress"; from: 0; to: 1
        duration: 455; easing.type: Easing.InOutSine
        onFinished: crossing.held = false
    }
}
