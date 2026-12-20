import QtQuick

// Dot-matrix illustrative icon renderer matching the reference widget suite.
// Paints strictly once via Canvas when kind/color/size changes (zero idle CPU on ARM64).
Item {
    id: root
    property string kind: "cloud-dots" // "music-note" | "sun-burst" | "diamond-ring" | "cloud-dots" | "cloud-rain" | "cloud-sun" | "sun-mini" | "compass-arrow" | "mascot-phone" | "earbuds"
    property color dotColor: "#FFFFFF"
    property color accentColor: "#D71921"
    property color mutedColor: "#4A4C52"
    property int size: 64

    implicitWidth: size
    implicitHeight: size
    width: size
    height: size

    onKindChanged: canvas.requestPaint()
    onDotColorChanged: canvas.requestPaint()
    onAccentColorChanged: canvas.requestPaint()
    onMutedColorChanged: canvas.requestPaint()
    onSizeChanged: canvas.requestPaint()

    Canvas {
        id: canvas
        anchors.fill: parent
        renderStrategy: Canvas.Cooperative
        antialiasing: true

        function drawDotGrid(ctx, grid, color, step, r, ox, oy) {
            ctx.fillStyle = color
            for (let y = 0; y < grid.length; ++y) {
                const row = grid[y]
                for (let x = 0; x < row.length; ++x) {
                    const ch = row[x]
                    if (ch === "1") {
                        ctx.beginPath()
                        ctx.arc(ox + (x + 0.5) * step, oy + (y + 0.5) * step, r, 0, Math.PI * 2)
                        ctx.fill()
                    }
                }
            }
        }

        onPaint: {
            const ctx = getContext("2d")
            ctx.clearRect(0, 0, width, height)
            const w = width
            const h = height
            const k = root.kind

            if (k === "music-note") {
                const g = [
                    "00111111",
                    "00100001",
                    "00111111",
                    "00100001",
                    "00100001",
                    "11100111",
                    "11100111"
                ]
                const step = Math.min(w, h) / 9.2
                const ox = (w - g[0].length * step) / 2
                const oy = (h - g.length * step) / 2
                drawDotGrid(ctx, g, root.dotColor.toString(), step, step * 0.36, ox, oy)
            } else if (k === "sun-burst") {
                const g = [
                    "000010000",
                    "000010000",
                    "000111000",
                    "010111010",
                    "111111111",
                    "010111010",
                    "000111000",
                    "000010000",
                    "000010000"
                ]
                const step = Math.min(w, h) / 10.0
                const ox = (w - g[0].length * step) / 2
                const oy = (h - g.length * step) / 2
                drawDotGrid(ctx, g, root.dotColor.toString(), step, step * 0.39, ox, oy)
                // subtle corner accent dots
                ctx.fillStyle = root.dotColor.toString()
                const pts = [[1.5,1.5],[7.5,1.5],[1.5,7.5],[7.5,7.5]]
                for (let i = 0; i < pts.length; ++i) {
                    ctx.beginPath()
                    ctx.arc(ox + pts[i][0] * step, oy + pts[i][1] * step, step * 0.25, 0, Math.PI * 2)
                    ctx.fill()
                }
            } else if (k === "diamond-ring") {
                const g = [
                    "00011000",
                    "00111100",
                    "01100110",
                    "11000011",
                    "11000011",
                    "01100110",
                    "00111100",
                    "00011000"
                ]
                const step = Math.min(w, h) / 9.0
                const ox = (w - g[0].length * step) / 2
                const oy = (h - g.length * step) / 2
                drawDotGrid(ctx, g, root.dotColor.toString(), step, step * 0.40, ox, oy)
            } else if (k === "compass-arrow") {
                const g = [
                    "00100",
                    "01110",
                    "11111",
                    "00100",
                    "00100",
                    "00100",
                    "01010",
                    "00100"
                ]
                const step = Math.min(w, h) / 8.8
                const ox = (w - g[0].length * step) / 2
                const oy = (h - g.length * step) / 2
                drawDotGrid(ctx, g, root.dotColor.toString(), step, step * 0.40, ox, oy)
            } else if (k === "cloud-dots" || k === "cloud-rain") {
                const g = [
                    "00001111000",
                    "00011111100",
                    "00111111110",
                    "01111111111",
                    "11111111111",
                    "01111111110",
                    "00000000000",
                    "00100100100",
                    "01001001000"
                ]
                const step = Math.min(w, h) / 11.8
                const ox = (w - g[0].length * step) / 2
                const oy = (h - g.length * step) / 2
                drawDotGrid(ctx, g, root.dotColor.toString(), step, step * 0.39, ox, oy)
            } else if (k === "cloud-sun") {
                const step = Math.min(w, h) / 10.5
                const ox = (w - 10 * step) / 2
                const oy = (h - 7.5 * step) / 2
                // sun dots top-left
                const sunPts = [[1.5,1],[3.2,0.7],[0.7,2.5],[2.4,2.0],[4.1,2.0],[1.2,3.6]]
                ctx.fillStyle = root.mutedColor.toString()
                for (let i = 0; i < sunPts.length; ++i) {
                    ctx.beginPath()
                    ctx.arc(ox + sunPts[i][0] * step, oy + sunPts[i][1] * step, step * 0.34, 0, Math.PI * 2)
                    ctx.fill()
                }
                const cloud = [
                    "0000111000",
                    "0001111100",
                    "0011111110",
                    "0111111111",
                    "0011111110"
                ]
                drawDotGrid(ctx, cloud, root.dotColor.toString(), step, step * 0.38, ox, oy + step * 2.2)
            } else if (k === "sun-mini") {
                const g = [
                    "00100",
                    "01110",
                    "11111",
                    "01110",
                    "00100"
                ]
                const step = Math.min(w, h) / 6.0
                const ox = (w - 5 * step) / 2
                const oy = (h - 5 * step) / 2
                drawDotGrid(ctx, g, root.dotColor.toString(), step, step * 0.37, ox, oy)
            } else if (k === "mascot-phone") {
                const g = [
                    "011111110",
                    "100000001",
                    "100000001",
                    "100101001",
                    "100000001",
                    "100101001",
                    "100010001",
                    "100000001",
                    "100000001",
                    "011111110"
                ]
                const step = Math.min(w, h) / 11.2
                const ox = (w - g[0].length * step) / 2
                const oy = (h - g.length * step) / 2
                drawDotGrid(ctx, g, root.dotColor.toString(), step, step * 0.34, ox, oy)
                // cute extra side dot above nose
                ctx.fillStyle = root.dotColor.toString()
                ctx.beginPath()
                ctx.arc(ox + 4.5 * step, oy + 4.5 * step, step * 0.28, 0, Math.PI * 2)
                ctx.fill()
            } else if (k === "earbuds") {
                // Clean dual wireless earbuds vector silhouette faithful to the CONNECT card
                const s = Math.min(w, h) / 100.0
                function safeEllipse(cx, cy, rx, ry, rot) {
                    ctx.save()
                    ctx.translate(cx, cy)
                    ctx.rotate(rot)
                    ctx.scale(rx, ry)
                    ctx.beginPath()
                    ctx.arc(0, 0, 1, 0, Math.PI * 2)
                    ctx.restore()
                    ctx.fill()
                }
                function safeRoundRect(x, y, rw, rh, rad) {
                    const rr = Math.min(rad, rw / 2, rh / 2)
                    ctx.beginPath()
                    ctx.moveTo(x + rr, y)
                    ctx.lineTo(x + rw - rr, y)
                    ctx.arcTo(x + rw, y, x + rw, y + rr, rr)
                    ctx.lineTo(x + rw, y + rh - rr)
                    ctx.arcTo(x + rw, y + rh, x + rw - rr, y + rh, rr)
                    ctx.lineTo(x + rr, y + rh)
                    ctx.arcTo(x, y + rh, x, y + rh - rr, rr)
                    ctx.lineTo(x, y + rr)
                    ctx.arcTo(x, y, x + rr, y, rr)
                    ctx.closePath()
                    ctx.fill()
                }
                ctx.save()
                ctx.scale(s, s)
                // Left earbud
                ctx.fillStyle = "#18191C"
                safeEllipse(30, 38, 12, 14, -0.25)
                safeRoundRect(24, 48, 8, 28, 4)
                ctx.fillStyle = "#FFFFFF"
                safeRoundRect(25.8, 52, 4.4, 21, 2.2)
                ctx.fillStyle = "#3A3C42"
                safeEllipse(39, 34, 6, 7.5, 0.2)
                ctx.fillStyle = "#121316"
                safeEllipse(42, 33, 4.2, 5.2, 0.3)
                ctx.fillStyle = "#D71921"
                ctx.beginPath(); ctx.arc(28, 54, 1.3, 0, Math.PI * 2); ctx.fill()

                // Right earbud
                ctx.fillStyle = "#18191C"
                safeEllipse(70, 38, 12, 14, 0.25)
                safeRoundRect(68, 48, 8, 28, 4)
                ctx.fillStyle = "#FFFFFF"
                safeRoundRect(69.8, 52, 4.4, 21, 2.2)
                ctx.fillStyle = "#3A3C42"
                safeEllipse(61, 34, 6, 7.5, -0.2)
                ctx.fillStyle = "#121316"
                safeEllipse(58, 33, 4.2, 5.2, -0.3)
                ctx.restore()
            }
        }
    }
}
