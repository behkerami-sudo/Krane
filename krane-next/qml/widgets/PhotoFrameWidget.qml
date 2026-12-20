import QtQuick
import KraneNext

// Reference F2 / I2 / C4: White rounded photo frame with inset rounded photograph.
// Supports user-configured local imagePath or 3 clean built-in monochrome editorial compositions.
RefTile {
    id: root
    widgetId: "photo_frame"
    sizePreset: "small"
    shape: "rect"
    tone: "light"
    contentPadding: 8

    property int variant: 0 // 0: pleated portrait mood | 1: architectural mirror | 2: studio daylight
    property string imagePath: ""

    Rectangle {
        anchors.fill: parent
        radius: 18
        color: root.variant === 2 ? "#E8EAEE" : "#22252A"
        clip: true

        Image {
            anchors.fill: parent
            visible: root.imagePath.length > 0 && status === Image.Ready
            source: root.imagePath.length > 0
                ? (root.imagePath.startsWith("file://") ? root.imagePath : "file://" + root.imagePath)
                : ""
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: true
        }

        // Built-in minimalist geometric photographic compositions (zero external URLs needed)
        Canvas {
            anchors.fill: parent
            visible: root.imagePath.length === 0
            renderStrategy: Canvas.Cooperative
            antialiasing: true

            onPaint: {
                const ctx = getContext("2d")
                const w = width
                const h = height
                if (root.variant === 0) {
                    // Warm-cool pleated glass/studio gradient inspired by F2
                    const g = ctx.createLinearGradient(0, 0, w, h)
                    g.addColorStop(0, "#E4E6EB")
                    g.addColorStop(0.55, "#A3AAB6")
                    g.addColorStop(1, "#3A3234")
                    ctx.fillStyle = g
                    ctx.fillRect(0, 0, w, h)
                    // Soft sunlit orb silhouette
                    const rg = ctx.createRadialGradient(w * 0.56, h * 0.42, 4, w * 0.56, h * 0.42, w * 0.38)
                    rg.addColorStop(0, "rgba(255,228,220,0.68)")
                    rg.addColorStop(0.6, "rgba(128,118,125,0.35)")
                    rg.addColorStop(1, "rgba(30,28,32,0.0)")
                    ctx.fillStyle = rg
                    ctx.fillRect(0, 0, w, h)
                    // Subtle vertical fluted light lines
                    for (let x = 0; x < w * 0.52; x += 6) {
                        ctx.fillStyle = "rgba(255,255,255,0.18)"
                        ctx.fillRect(x, 0, 2, h)
                    }
                    // Diagonal accent stripes bottom-right
                    ctx.fillStyle = "rgba(215,25,33,0.42)"
                    ctx.fillRect(w * 0.72, h * 0.58, w * 0.06, h * 0.42)
                    ctx.fillStyle = "rgba(28,32,48,0.58)"
                    ctx.fillRect(w * 0.80, h * 0.58, w * 0.20, h * 0.42)
                } else if (root.variant === 1) {
                    // Moody dark slate sky & architectural reflection inspired by I2
                    const g = ctx.createLinearGradient(0, 0, 0, h)
                    g.addColorStop(0, "#D9E1E8")
                    g.addColorStop(0.5, "#8E9EA9")
                    g.addColorStop(1, "#1E2228")
                    ctx.fillStyle = g
                    ctx.fillRect(0, 0, w, h)
                    ctx.fillStyle = "#2A2F36"
                    ctx.beginPath()
                    ctx.moveTo(w * 0.12, h)
                    ctx.lineTo(w * 0.36, h * 0.38)
                    ctx.lineTo(w * 0.74, h * 0.34)
                    ctx.lineTo(w * 0.96, h)
                    ctx.closePath()
                    ctx.fill()
                    ctx.strokeStyle = "#F5F7FA"
                    ctx.lineWidth = 3
                    ctx.strokeRect(w * 0.38, h * 0.14, w * 0.18, h * 0.26)
                } else {
                    // Bright minimalist high-key studio frame inspired by C4
                    const g = ctx.createLinearGradient(0, 0, w, h)
                    g.addColorStop(0, "#F6F7F9")
                    g.addColorStop(0.65, "#DDE1E7")
                    g.addColorStop(1, "#BFC6D0")
                    ctx.fillStyle = g
                    ctx.fillRect(0, 0, w, h)
                    ctx.fillStyle = "#FFFFFF"
                    ctx.beginPath()
                    ctx.arc(w * 0.52, h * 0.42, w * 0.22, 0, Math.PI * 2)
                    ctx.fill()
                    ctx.fillStyle = "#9BA3B0"
                    ctx.beginPath()
                    ctx.moveTo(w * 0.14, h)
                    ctx.quadraticCurveTo(w * 0.45, h * 0.48, w * 0.88, h)
                    ctx.closePath()
                    ctx.fill()
                    ctx.fillStyle = "#22252A"
                    ctx.fillRect(w * 0.44, h * 0.16, w * 0.10, h * 0.18)
                }
            }
        }
    }
}
