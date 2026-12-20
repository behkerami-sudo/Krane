import QtQuick
import KraneNext

// Reference G1: White circular analog clock with perimeter ticks, black hands, and red second hand.
RefTile {
    id: root
    widgetId: "analog_clock_light"
    sizePreset: "small"
    shape: "circle"
    tone: "light"
    contentPadding: 0

    property int hourVal: 10
    property int minVal: 10
    property int secVal: 8

    function syncTime() {
        const now = new Date()
        root.hourVal = now.getHours() % 12
        root.minVal = now.getMinutes()
        root.secVal = now.getSeconds()
        clockCanvas.requestPaint()
    }

    Component.onCompleted: syncTime()

    Timer {
        interval: 1000
        repeat: true
        running: root.visible && Theme.desktopActive
        onTriggered: root.syncTime()
    }

    Canvas {
        id: clockCanvas
        anchors.fill: parent
        renderStrategy: Canvas.Cooperative
        antialiasing: true

        onPaint: {
            const ctx = getContext("2d")
            ctx.clearRect(0, 0, width, height)
            const cx = width / 2
            const cy = height / 2
            const rad = Math.min(width, height) * 0.45

            // 60 tick marks around perimeter
            for (let i = 0; i < 60; ++i) {
                const ang = (i / 60.0) * Math.PI * 2 - Math.PI / 2
                const isMajor = (i % 5 === 0)
                const inner = isMajor ? rad * 0.85 : rad * 0.92
                ctx.beginPath()
                ctx.moveTo(cx + Math.cos(ang) * inner, cy + Math.sin(ang) * inner)
                ctx.lineTo(cx + Math.cos(ang) * rad, cy + Math.sin(ang) * rad)
                ctx.strokeStyle = isMajor ? "#151618" : "#62666E"
                ctx.lineWidth = isMajor ? 2.0 : 1.1
                ctx.lineCap = "round"
                ctx.stroke()
            }

            // Hour hand
            const hAng = ((root.hourVal + root.minVal / 60.0) / 12.0) * Math.PI * 2 - Math.PI / 2
            ctx.beginPath()
            ctx.moveTo(cx, cy)
            ctx.lineTo(cx + Math.cos(hAng) * rad * 0.48, cy + Math.sin(hAng) * rad * 0.48)
            ctx.strokeStyle = "#151618"
            ctx.lineWidth = 3.2
            ctx.lineCap = "round"
            ctx.stroke()

            // Minute hand
            const mAng = ((root.minVal + root.secVal / 60.0) / 60.0) * Math.PI * 2 - Math.PI / 2
            ctx.beginPath()
            ctx.moveTo(cx, cy)
            ctx.lineTo(cx + Math.cos(mAng) * rad * 0.68, cy + Math.sin(mAng) * rad * 0.68)
            ctx.strokeStyle = "#151618"
            ctx.lineWidth = 2.6
            ctx.lineCap = "round"
            ctx.stroke()

            // Red second hand with circular tip counter-weight
            const sAng = (root.secVal / 60.0) * Math.PI * 2 - Math.PI / 2
            ctx.beginPath()
            ctx.moveTo(cx - Math.cos(sAng) * rad * 0.16, cy - Math.sin(sAng) * rad * 0.16)
            ctx.lineTo(cx + Math.cos(sAng) * rad * 0.78, cy + Math.sin(sAng) * rad * 0.78)
            ctx.strokeStyle = "#D71921"
            ctx.lineWidth = 1.6
            ctx.lineCap = "round"
            ctx.stroke()

            // Prominent red dot along second hand matching reference
            ctx.beginPath()
            ctx.arc(cx + Math.cos(sAng) * rad * 0.56, cy + Math.sin(sAng) * rad * 0.56, 3.6, 0, Math.PI * 2)
            ctx.fillStyle = "#D71921"
            ctx.fill()

            // Center cap
            ctx.beginPath()
            ctx.arc(cx, cy, 2.8, 0, Math.PI * 2)
            ctx.fillStyle = "#151618"
            ctx.fill()
        }
    }
}
