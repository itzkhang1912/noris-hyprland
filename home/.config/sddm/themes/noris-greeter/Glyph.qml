import QtQuick

// Small dependency-free icon set drawn with Canvas.
// kind: power | reboot | sleep | lock | eye
Item {
    id: glyph

    property string kind: "power"
    property color color: "#cdd6f4"

    onColorChanged: canvas.requestPaint()
    onKindChanged: canvas.requestPaint()

    Canvas {
        id: canvas
        anchors.fill: parent

        onPaint: {
            var ctx = getContext("2d")
            ctx.clearRect(0, 0, width, height)

            var w = width, h = height
            var cx = w / 2, cy = h / 2
            var unit = Math.min(w, h)

            ctx.lineCap = "round"
            ctx.lineJoin = "round"
            ctx.lineWidth = Math.max(1.5, unit * 0.085)
            ctx.strokeStyle = glyph.color
            ctx.fillStyle = glyph.color

            if (glyph.kind === "power") {
                var r = unit * 0.30
                ctx.beginPath()
                ctx.arc(cx, cy, r, -Math.PI * 0.32, Math.PI * 1.32)
                ctx.stroke()
                ctx.beginPath()
                ctx.moveTo(cx, cy - r * 1.45)
                ctx.lineTo(cx, cy - r * 0.05)
                ctx.stroke()
            } else if (glyph.kind === "reboot") {
                var r2 = unit * 0.31
                var a1 = Math.PI * 1.35
                ctx.beginPath()
                ctx.arc(cx, cy, r2, -Math.PI * 0.15, a1)
                ctx.stroke()
                var tx = -Math.sin(a1), ty = Math.cos(a1)
                var nx = Math.cos(a1), ny = Math.sin(a1)
                var ex = cx + r2 * Math.cos(a1), ey = cy + r2 * Math.sin(a1)
                var s = r2 * 0.55
                ctx.beginPath()
                ctx.moveTo(ex - tx * s + nx * s * 0.65, ey - ty * s + ny * s * 0.65)
                ctx.lineTo(ex, ey)
                ctx.lineTo(ex - tx * s - nx * s * 0.65, ey - ty * s - ny * s * 0.65)
                ctx.stroke()
            } else if (glyph.kind === "sleep") {
                var r3 = unit * 0.34
                ctx.beginPath()
                ctx.arc(cx, cy, r3, 0, Math.PI * 2)
                ctx.fill()
                ctx.globalCompositeOperation = "destination-out"
                ctx.beginPath()
                ctx.arc(cx + r3 * 0.62, cy - r3 * 0.48, r3 * 0.95, 0, Math.PI * 2)
                ctx.fill()
                ctx.globalCompositeOperation = "source-over"
            } else if (glyph.kind === "hibernate") {
                var zs = [
                    { x: cx - unit * 0.20, y: cy - unit * 0.24, s: unit * 0.18 },
                    { x: cx + unit * 0.02, y: cy - unit * 0.02, s: unit * 0.26 }
                ]
                for (var i = 0; i < zs.length; i++) {
                    var z = zs[i]
                    ctx.beginPath()
                    ctx.moveTo(z.x, z.y)
                    ctx.lineTo(z.x + z.s, z.y)
                    ctx.lineTo(z.x, z.y + z.s)
                    ctx.lineTo(z.x + z.s, z.y + z.s)
                    ctx.stroke()
                }
            } else if (glyph.kind === "lock") {
                var bw = unit * 0.52, bh = unit * 0.40
                var bx = cx - bw / 2, by = cy - bh * 0.05
                ctx.beginPath()
                ctx.arc(cx, by, bw * 0.32, Math.PI, Math.PI * 2)
                ctx.stroke()
                ctx.beginPath()
                ctx.rect(bx, by, bw, bh)
                ctx.stroke()
            } else if (glyph.kind === "arrow") {
                var len = unit * 0.30
                ctx.beginPath()
                ctx.moveTo(cx - len, cy)
                ctx.lineTo(cx + len, cy)
                ctx.stroke()
                ctx.beginPath()
                ctx.moveTo(cx + len - unit * 0.11, cy - unit * 0.11)
                ctx.lineTo(cx + len, cy)
                ctx.lineTo(cx + len - unit * 0.11, cy + unit * 0.11)
                ctx.stroke()
            } else if (glyph.kind === "user") {
                var hr = unit * 0.15
                ctx.beginPath()
                ctx.arc(cx, cy - unit * 0.10, hr, 0, Math.PI * 2)
                ctx.stroke()
                ctx.beginPath()
                ctx.arc(cx, cy + unit * 0.32, unit * 0.28, Math.PI, Math.PI * 2)
                ctx.stroke()
            } else if (glyph.kind === "eye" || glyph.kind === "eyeOff") {
                var ew = unit * 0.40, eh = ew * 0.60
                ctx.beginPath()
                ctx.moveTo(cx - ew, cy)
                ctx.quadraticCurveTo(cx, cy - eh * 1.6, cx + ew, cy)
                ctx.quadraticCurveTo(cx, cy + eh * 1.6, cx - ew, cy)
                ctx.stroke()
                ctx.beginPath()
                ctx.arc(cx, cy, eh * 0.42, 0, Math.PI * 2)
                ctx.fill()
                if (glyph.kind === "eyeOff") {
                    ctx.beginPath()
                    ctx.moveTo(cx - ew * 0.95, cy + eh * 1.15)
                    ctx.lineTo(cx + ew * 0.95, cy - eh * 1.15)
                    ctx.stroke()
                }
            }
        }
    }
}
