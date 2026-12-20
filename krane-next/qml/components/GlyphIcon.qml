import QtQuick

// Lightweight vector glyph icon painter tuned to the reference widget system.
// Renders strictly once per color/name/size change via Canvas (zero shader/SVG duplication overhead).
Item {
    id: root
    property string name: "wifi"
    property color iconColor: "#151618"
    property color accentColor: "#D71921"
    property int size: 22
    property real strokeWidth: 1.8

    implicitWidth: size
    implicitHeight: size
    width: size
    height: size

    onNameChanged: canvas.requestPaint()
    onIconColorChanged: canvas.requestPaint()
    onAccentColorChanged: canvas.requestPaint()
    onSizeChanged: canvas.requestPaint()
    onStrokeWidthChanged: canvas.requestPaint()

    Canvas {
        id: canvas
        anchors.fill: parent
        renderStrategy: Canvas.Cooperative
        antialiasing: true

        onPaint: {
            const ctx = getContext("2d")
            ctx.clearRect(0, 0, width, height)
            const s = Math.min(width, height) / 24.0
            ctx.save()
            ctx.scale(s, s)
            ctx.strokeStyle = root.iconColor.toString()
            ctx.fillStyle = root.iconColor.toString()
            ctx.lineWidth = root.strokeWidth
            ctx.lineCap = "round"
            ctx.lineJoin = "round"

            const n = root.name
            if (n === "wifi") {
                ctx.beginPath(); ctx.arc(12, 18.5, 1.3, 0, Math.PI * 2); ctx.fill()
                ctx.beginPath(); ctx.arc(12, 18.5, 5.2, -Math.PI * 0.78, -Math.PI * 0.22); ctx.stroke()
                ctx.beginPath(); ctx.arc(12, 18.5, 9.2, -Math.PI * 0.78, -Math.PI * 0.22); ctx.stroke()
                ctx.beginPath(); ctx.arc(12, 18.5, 13.0, -Math.PI * 0.76, -Math.PI * 0.24); ctx.stroke()
            } else if (n === "wifi-half") {
                ctx.beginPath(); ctx.arc(12, 18.5, 1.2, 0, Math.PI * 2); ctx.fill()
                ctx.beginPath(); ctx.moveTo(5.2, 12.2); ctx.arc(12, 18.5, 9.2, -Math.PI * 0.76, -Math.PI * 0.24); ctx.lineTo(12, 18.5); ctx.closePath(); ctx.fill()
            } else if (n === "bluetooth") {
                ctx.beginPath()
                ctx.moveTo(7.5, 7.5); ctx.lineTo(16.5, 16.5); ctx.lineTo(12, 20.5); ctx.lineTo(12, 3.5); ctx.lineTo(16.5, 7.5); ctx.lineTo(7.5, 16.5)
                ctx.stroke()
            } else if (n === "airplane") {
                ctx.beginPath()
                ctx.moveTo(12, 3); ctx.lineTo(13.6, 8.8); ctx.lineTo(20.5, 13.5); ctx.lineTo(20.5, 15.5); ctx.lineTo(13.5, 12.8)
                ctx.lineTo(13.2, 18); ctx.lineTo(16, 20.2); ctx.lineTo(16, 21.5); ctx.lineTo(12, 20.3); ctx.lineTo(8, 21.5)
                ctx.lineTo(8, 20.2); ctx.lineTo(10.8, 18); ctx.lineTo(10.5, 12.8); ctx.lineTo(3.5, 15.5); ctx.lineTo(3.5, 13.5)
                ctx.lineTo(10.4, 8.8); ctx.closePath()
                ctx.fill()
            } else if (n === "battery-saver") {
                ctx.beginPath()
                ctx.moveTo(9.5, 3); ctx.lineTo(14.5, 3); ctx.lineTo(14.5, 5); ctx.lineTo(17, 5); ctx.lineTo(17, 21); ctx.lineTo(7, 21); ctx.lineTo(7, 5); ctx.lineTo(9.5, 5); ctx.closePath()
                ctx.stroke()
                ctx.beginPath(); ctx.moveTo(12, 9.5); ctx.lineTo(12, 16.5); ctx.moveTo(8.5, 13); ctx.lineTo(15.5, 13); ctx.stroke()
            } else if (n === "cast") {
                ctx.beginPath(); ctx.moveTo(3, 8); ctx.lineTo(3, 5.5); ctx.lineTo(21, 5.5); ctx.lineTo(21, 18.5); ctx.lineTo(13.5, 18.5); ctx.stroke()
                ctx.beginPath(); ctx.arc(3.5, 18.5, 1.3, 0, Math.PI * 2); ctx.fill()
                ctx.beginPath(); ctx.arc(3.5, 18.5, 4.4, -Math.PI / 2, 0); ctx.stroke()
                ctx.beginPath(); ctx.arc(3.5, 18.5, 7.6, -Math.PI / 2, 0); ctx.stroke()
            } else if (n === "data-saver") {
                ctx.beginPath(); ctx.arc(12, 12, 8.2, 0.25, Math.PI * 1.4); ctx.stroke()
                ctx.beginPath(); ctx.arc(12, 12, 8.2, -Math.PI * 0.45, 0.02); ctx.stroke()
                ctx.beginPath(); ctx.moveTo(12, 8.5); ctx.lineTo(12, 15.5); ctx.moveTo(8.5, 12); ctx.lineTo(15.5, 12); ctx.stroke()
            } else if (n === "qr") {
                ctx.strokeRect(4, 4, 6.2, 6.2)
                ctx.strokeRect(13.8, 4, 6.2, 6.2)
                ctx.strokeRect(4, 13.8, 6.2, 6.2)
                ctx.fillRect(6.2, 6.2, 2, 2)
                ctx.fillRect(16, 6.2, 2, 2)
                ctx.fillRect(6.2, 16, 2, 2)
                ctx.fillRect(14, 14, 2.2, 2.2)
                ctx.fillRect(18, 14, 2, 2)
                ctx.fillRect(16, 16, 2, 2)
                ctx.fillRect(14, 18, 2, 2)
                ctx.fillRect(18, 18, 2, 2)
            } else if (n === "dnd") {
                ctx.beginPath(); ctx.arc(12, 12, 8.5, 0, Math.PI * 2); ctx.stroke()
                ctx.beginPath(); ctx.moveTo(8, 12); ctx.lineTo(16, 12); ctx.stroke()
            } else if (n === "torch") {
                ctx.beginPath()
                ctx.moveTo(7.5, 4); ctx.lineTo(16.5, 4); ctx.lineTo(16.5, 7); ctx.lineTo(14.3, 10.5); ctx.lineTo(14.3, 20.5); ctx.lineTo(9.7, 20.5); ctx.lineTo(9.7, 10.5); ctx.lineTo(7.5, 7); ctx.closePath()
                ctx.stroke()
                ctx.beginPath(); ctx.moveTo(8.3, 7); ctx.lineTo(15.7, 7); ctx.stroke()
                ctx.beginPath(); ctx.arc(12, 13.8, 1.0, 0, Math.PI * 2); ctx.fill()
            } else if (n === "extra-dim") {
                ctx.beginPath(); ctx.arc(12, 12, 8.5, 0, Math.PI * 2); ctx.stroke()
                ctx.beginPath(); ctx.moveTo(12, 7.5); ctx.lineTo(12, 16.5); ctx.moveTo(8.5, 13); ctx.lineTo(12, 16.5); ctx.lineTo(15.5, 13); ctx.stroke()
            } else if (n === "nearby") {
                ctx.beginPath()
                ctx.moveTo(7.5, 15.5); ctx.lineTo(7.5, 8.5); ctx.arc(9.8, 8.5, 2.3, Math.PI, 0); ctx.lineTo(12.1, 15.5); ctx.arc(14.4, 15.5, 2.3, Math.PI, 0, true); ctx.lineTo(16.7, 8.5)
                ctx.stroke()
            } else if (n === "hotspot") {
                ctx.beginPath(); ctx.arc(12, 13, 1.5, 0, Math.PI * 2); ctx.fill()
                ctx.beginPath(); ctx.arc(12, 13, 5.0, -Math.PI * 1.15, Math.PI * 0.15); ctx.stroke()
                ctx.beginPath(); ctx.arc(12, 13, 8.5, -Math.PI * 1.15, Math.PI * 0.15); ctx.stroke()
            } else if (n === "terminal") {
                ctx.strokeRect(3.5, 5.5, 17, 13)
                ctx.beginPath(); ctx.moveTo(7, 10); ctx.lineTo(11, 10); ctx.moveTo(7, 14); ctx.lineTo(14.5, 14); ctx.moveTo(13.5, 10); ctx.lineTo(17, 10); ctx.stroke()
            } else if (n === "drop") {
                ctx.beginPath()
                ctx.moveTo(12, 3.5)
                ctx.bezierCurveTo(16.5, 9.5, 18.2, 12.8, 18.2, 15.5)
                ctx.arc(12, 15.5, 6.2, 0, Math.PI)
                ctx.bezierCurveTo(5.8, 12.8, 7.5, 9.5, 12, 3.5)
                ctx.closePath(); ctx.stroke()
                ctx.beginPath(); ctx.moveTo(12, 4.5); ctx.lineTo(12, 21.5)
                ctx.arc(12, 15.5, 6.2, Math.PI * 0.5, Math.PI)
                ctx.bezierCurveTo(5.8, 12.8, 7.5, 9.5, 12, 4.5)
                ctx.fill()
            } else if (n === "camera-off") {
                ctx.strokeRect(3.5, 6.5, 12.5, 11)
                ctx.beginPath(); ctx.moveTo(16, 10); ctx.lineTo(20.5, 7.5); ctx.lineTo(20.5, 16.5); ctx.lineTo(16, 14); ctx.stroke()
                ctx.beginPath(); ctx.moveTo(4.5, 4.5); ctx.lineTo(19.5, 19.5); ctx.stroke()
            } else if (n === "video") {
                ctx.strokeRect(3.5, 6.5, 12.5, 11)
                ctx.beginPath(); ctx.moveTo(16, 10); ctx.lineTo(20.5, 7.5); ctx.lineTo(20.5, 16.5); ctx.lineTo(16, 14); ctx.stroke()
            } else if (n === "mic-off") {
                ctx.beginPath(); ctx.arc(12, 8.2, 3.1, Math.PI, 0); ctx.lineTo(15.1, 12.5); ctx.arc(12, 12.5, 3.1, 0, Math.PI); ctx.closePath(); ctx.stroke()
                ctx.beginPath(); ctx.arc(12, 12.5, 6.0, 0.15 * Math.PI, 0.85 * Math.PI); ctx.stroke()
                ctx.beginPath(); ctx.moveTo(12, 18.5); ctx.lineTo(12, 21); ctx.stroke()
                ctx.beginPath(); ctx.moveTo(4.5, 4.5); ctx.lineTo(19.5, 19.5); ctx.stroke()
            } else if (n === "focus") {
                ctx.beginPath()
                ctx.moveTo(4, 9); ctx.lineTo(4, 4); ctx.lineTo(9, 4)
                ctx.moveTo(15, 4); ctx.lineTo(20, 4); ctx.lineTo(20, 9)
                ctx.moveTo(20, 15); ctx.lineTo(20, 20); ctx.lineTo(15, 20)
                ctx.moveTo(9, 20); ctx.lineTo(4, 20); ctx.lineTo(4, 15)
                ctx.stroke()
                ctx.beginPath(); ctx.arc(12, 12, 3.0, 0, Math.PI * 2); ctx.stroke()
            } else if (n === "home") {
                ctx.beginPath()
                ctx.moveTo(4, 11); ctx.lineTo(12, 4); ctx.lineTo(20, 11); ctx.lineTo(20, 20); ctx.lineTo(4, 20); ctx.closePath()
                ctx.stroke()
                ctx.beginPath(); ctx.moveTo(10, 20); ctx.lineTo(10, 13.5); ctx.lineTo(14, 13.5); ctx.lineTo(14, 20); ctx.stroke()
            } else if (n === "mobile-data") {
                ctx.beginPath()
                ctx.moveTo(7, 4); ctx.lineTo(14.5, 4); ctx.lineTo(18, 7.5); ctx.lineTo(18, 20); ctx.lineTo(7, 20); ctx.closePath()
                ctx.stroke()
                ctx.beginPath(); ctx.moveTo(10, 9); ctx.lineTo(10, 13); ctx.moveTo(12.5, 9); ctx.lineTo(12.5, 15); ctx.moveTo(15, 9); ctx.lineTo(15, 13); ctx.stroke()
            } else if (n === "silent") {
                ctx.beginPath(); ctx.moveTo(5, 9); ctx.lineTo(9, 9); ctx.lineTo(14, 4.5); ctx.lineTo(14, 19.5); ctx.lineTo(9, 15); ctx.lineTo(5, 15); ctx.closePath(); ctx.stroke()
                ctx.beginPath(); ctx.moveTo(4.5, 4.5); ctx.lineTo(19.5, 19.5); ctx.stroke()
            } else if (n === "dark-mode") {
                ctx.beginPath(); ctx.arc(12, 12, 8.2, 0, Math.PI * 2); ctx.stroke()
                ctx.beginPath(); ctx.arc(12, 12, 8.2, Math.PI * 0.5, Math.PI * 1.5); ctx.closePath(); ctx.fill()
            } else if (n === "rotate") {
                ctx.beginPath(); ctx.moveTo(7, 9); ctx.lineTo(12, 4); ctx.lineTo(17, 9); ctx.lineTo(12, 14); ctx.closePath(); ctx.stroke()
                ctx.beginPath(); ctx.moveTo(10.5, 18.5); ctx.lineTo(14.5, 18.5); ctx.stroke()
                ctx.beginPath(); ctx.arc(12, 12, 8.8, -Math.PI * 0.15, Math.PI * 0.42); ctx.stroke()
                ctx.beginPath(); ctx.arc(12, 12, 8.8, Math.PI * 0.85, Math.PI * 1.42); ctx.stroke()
            } else if (n === "location") {
                ctx.beginPath()
                ctx.moveTo(12, 21)
                ctx.bezierCurveTo(6.5, 15, 5.5, 12.2, 5.5, 9.6)
                ctx.arc(12, 9.6, 6.5, Math.PI, 0)
                ctx.bezierCurveTo(18.5, 12.2, 17.5, 15, 12, 21)
                ctx.closePath(); ctx.stroke()
                ctx.beginPath(); ctx.arc(12, 9.6, 2.3, 0, Math.PI * 2); ctx.stroke()
            } else if (n === "location-off") {
                ctx.beginPath()
                ctx.moveTo(12, 21)
                ctx.bezierCurveTo(6.5, 15, 5.5, 12.2, 5.5, 9.6)
                ctx.arc(12, 9.6, 6.5, Math.PI, 0)
                ctx.bezierCurveTo(18.5, 12.2, 17.5, 15, 12, 21)
                ctx.closePath(); ctx.stroke()
                ctx.beginPath(); ctx.arc(12, 9.6, 2.2, 0, Math.PI * 2); ctx.stroke()
                ctx.beginPath(); ctx.moveTo(4.5, 4.5); ctx.lineTo(19.5, 19.5); ctx.stroke()
            } else if (n === "moon") {
                ctx.beginPath()
                ctx.arc(12.2, 12, 7.6, -Math.PI * 0.65, Math.PI * 0.85)
                ctx.bezierCurveTo(11.5, 14.2, 12.0, 9.5, 9.0, 5.1)
                ctx.closePath(); ctx.stroke()
            } else if (n === "bedtime") {
                ctx.beginPath()
                ctx.arc(11.2, 12.6, 7.0, -Math.PI * 0.62, Math.PI * 0.86)
                ctx.bezierCurveTo(10.5, 14.2, 11.2, 10.2, 8.8, 6.2)
                ctx.closePath(); ctx.fill()
                ctx.beginPath(); ctx.moveTo(17.5, 4.5); ctx.lineTo(17.5, 8.5); ctx.moveTo(15.5, 6.5); ctx.lineTo(19.5, 6.5); ctx.stroke()
            } else if (n === "equalizer") {
                for (let i = 0; i < 3; ++i) {
                    const y = 7 + i * 5
                    ctx.beginPath(); ctx.arc(5.5, y, 1.0, 0, Math.PI * 2); ctx.fill()
                    ctx.beginPath(); ctx.moveTo(9, y); ctx.lineTo(19, y); ctx.stroke()
                }
            } else if (n === "remote") {
                ctx.strokeRect(7.5, 3.5, 9, 17)
                ctx.beginPath(); ctx.arc(12, 8.2, 1.9, 0, Math.PI * 2); ctx.stroke()
                ctx.fillRect(9.8, 12.8, 1.5, 1.5)
                ctx.fillRect(12.7, 12.8, 1.5, 1.5)
                ctx.fillRect(9.8, 15.8, 1.5, 1.5)
                ctx.fillRect(12.7, 15.8, 1.5, 1.5)
            } else if (n === "record") {
                ctx.beginPath(); ctx.arc(12, 12, 8.4, 0, Math.PI * 2); ctx.stroke()
                ctx.beginPath(); ctx.arc(12, 12, 4.2, 0, Math.PI * 2); ctx.fill()
            } else if (n === "calculator") {
                ctx.strokeRect(4, 4, 16, 16)
                ctx.beginPath(); ctx.moveTo(4, 12); ctx.lineTo(20, 12); ctx.moveTo(12, 4); ctx.lineTo(12, 20); ctx.stroke()
                ctx.beginPath(); ctx.moveTo(6.3, 8); ctx.lineTo(9.7, 8); ctx.moveTo(8, 6.3); ctx.lineTo(8, 9.7); ctx.stroke()
                ctx.beginPath(); ctx.moveTo(14.3, 8); ctx.lineTo(17.7, 8); ctx.stroke()
                ctx.beginPath(); ctx.moveTo(6.5, 14.5); ctx.lineTo(9.5, 17.5); ctx.moveTo(9.5, 14.5); ctx.lineTo(6.5, 17.5); ctx.stroke()
                ctx.beginPath(); ctx.moveTo(14.5, 15); ctx.lineTo(17.5, 15); ctx.moveTo(14.5, 17.5); ctx.lineTo(17.5, 17.5); ctx.stroke()
            } else if (n === "nfc") {
                ctx.strokeRect(4, 4, 16, 16)
                ctx.strokeRect(7.5, 7.5, 9, 9)
                ctx.beginPath(); ctx.moveTo(10.5, 10.5); ctx.lineTo(13.5, 10.5); ctx.lineTo(13.5, 13.5); ctx.lineTo(10.5, 13.5); ctx.stroke()
            } else if (n === "arrow-up") {
                ctx.beginPath(); ctx.moveTo(12, 20); ctx.lineTo(12, 4.5); ctx.moveTo(5.5, 11); ctx.lineTo(12, 4.5); ctx.lineTo(18.5, 11); ctx.stroke()
            } else if (n === "chevron-up") {
                ctx.beginPath(); ctx.moveTo(6, 15); ctx.lineTo(12, 9); ctx.lineTo(18, 15); ctx.stroke()
            } else if (n === "chevron-down") {
                ctx.beginPath(); ctx.moveTo(6, 9); ctx.lineTo(12, 15); ctx.lineTo(18, 9); ctx.stroke()
            } else if (n === "coords") {
                ctx.beginPath(); ctx.arc(12, 12, 7.5, 0, Math.PI * 2); ctx.stroke()
                ctx.beginPath(); ctx.moveTo(12, 4.5); ctx.lineTo(12, 19.5); ctx.stroke()
            } else if (n === "latitude") {
                ctx.beginPath(); ctx.arc(12, 12, 7.5, 0, Math.PI * 2); ctx.stroke()
                ctx.beginPath(); ctx.moveTo(4.5, 12); ctx.lineTo(19.5, 12); ctx.stroke()
            } else if (n === "mountain") {
                ctx.beginPath(); ctx.moveTo(3.5, 18); ctx.lineTo(10, 7.5); ctx.lineTo(14.2, 14); ctx.lineTo(16.8, 10.5); ctx.lineTo(20.5, 18); ctx.closePath(); ctx.stroke()
            } else if (n === "clock-small") {
                ctx.beginPath(); ctx.arc(12, 12, 8.2, 0, Math.PI * 2); ctx.stroke()
                ctx.beginPath(); ctx.moveTo(12, 7.2); ctx.lineTo(12, 12); ctx.lineTo(15.2, 14); ctx.stroke()
            } else if (n === "spotify") {
                ctx.beginPath(); ctx.arc(12, 12, 9.5, 0, Math.PI * 2); ctx.fill()
                ctx.strokeStyle = root.accentColor.toString()
                ctx.lineWidth = 1.9
                ctx.beginPath(); ctx.arc(11.5, 16.5, 9.5, -Math.PI * 0.72, -Math.PI * 0.25); ctx.stroke()
                ctx.beginPath(); ctx.arc(11.5, 16.5, 6.4, -Math.PI * 0.72, -Math.PI * 0.26); ctx.stroke()
                ctx.beginPath(); ctx.arc(11.5, 16.5, 3.5, -Math.PI * 0.72, -Math.PI * 0.28); ctx.stroke()
            } else if (n === "battery-ring") {
                ctx.beginPath(); ctx.arc(12, 12, 8.0, 0.25, Math.PI * 1.42); ctx.stroke()
                ctx.beginPath(); ctx.arc(12, 12, 8.0, -Math.PI * 0.45, 0.02); ctx.stroke()
            }
            ctx.restore()
        }
    }
}
