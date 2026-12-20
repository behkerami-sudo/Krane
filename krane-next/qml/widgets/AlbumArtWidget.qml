import QtQuick
import KraneNext

// Reference H6: Square album artwork card with striped monochrome art fallback and Spotify badge.
RefTile {
    id: root
    widgetId: "album_art"
    sizePreset: "small"
    shape: "rect"
    tone: "dark"
    contentPadding: 0
    clipContent: true
    pressedFeedback: tap.pressed

    MouseArea {
        id: tap
        anchors.fill: parent
        enabled: !root.editMode
        cursorShape: Qt.PointingHandCursor
        onClicked: if (mprisService.hasPlayer) mprisService.playPause()
    }

    // Live MPRIS album artwork when available
    Image {
        anchors.fill: parent
        visible: mprisService.artUrl.length > 0
        source: mprisService.artUrl
        fillMode: Image.PreserveAspectCrop
    }

    // Faithful monochrome vertical-slat editorial fallback art matching reference H6
    Canvas {
        anchors.fill: parent
        visible: mprisService.artUrl.length === 0
        renderStrategy: Canvas.Cooperative
        onPaint: {
            const ctx = getContext("2d")
            ctx.fillStyle = "#18191C"
            ctx.fillRect(0, 0, width, height)
            const bars = 28
            const bw = width / bars
            for (let i = 0; i < bars; ++i) {
                const t = i / (bars - 1)
                const wave = Math.sin(t * Math.PI)
                const lum = Math.round(45 + wave * 155 * (i % 2 === 0 ? 1.0 : 0.42))
                const grad = ctx.createLinearGradient(0, 0, 0, height)
                grad.addColorStop(0, "rgb(" + Math.round(lum * 0.55) + "," + Math.round(lum * 0.56) + "," + Math.round(lum * 0.58) + ")")
                grad.addColorStop(0.42, "rgb(" + lum + "," + lum + "," + Math.min(255, lum + 6) + ")")
                grad.addColorStop(0.75, "rgb(" + Math.round(lum * 0.72) + "," + Math.round(lum * 0.72) + "," + Math.round(lum * 0.74) + ")")
                grad.addColorStop(1, "rgb(" + Math.round(lum * 0.35) + "," + Math.round(lum * 0.35) + "," + Math.round(lum * 0.38) + ")")
                ctx.fillStyle = grad
                ctx.fillRect(i * bw, 0, bw + 0.5, height)
            }
            // Subtle centered silhouette vignette
            const rg = ctx.createRadialGradient(width * 0.48, height * 0.45, width * 0.08, width * 0.5, height * 0.5, width * 0.62)
            rg.addColorStop(0, "rgba(0,0,0,0.0)")
            rg.addColorStop(1, "rgba(0,0,0,0.45)")
            ctx.fillStyle = rg
            ctx.fillRect(0, 0, width, height)
        }
    }

    GlyphIcon {
        anchors.top: parent.top
        anchors.right: parent.right
        anchors.margins: 10
        name: "spotify"
        iconColor: "#FFFFFF"
        accentColor: "#1B1B1D"
        size: 22
    }
}
