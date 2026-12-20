import QtQuick
import KraneNext

// Reference C3: Dark circular minimalist analog clock with thick hands and red second dot.
RefTile {
    id: root
    widgetId: "analog_clock_dark"
    sizePreset: "small"
    shape: "circle"
    tone: "dark"
    contentPadding: 0

    property int hourVal: 10
    property int minVal: 12
    property int secVal: 34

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
            const rad = Math.min(width, height) * 0.41

            // Thick white hour hand
            const hAng = ((root.hourVal + root.minVal / 60.0) / 12.0) * Math.PI * 2 - Math.PI / 2
            ctx.beginPath()
            ctx.moveTo(cx, cy)
            ctx.lineTo(cx + Math.cos(hAng) * rad * 0.50, cy + Math.sin(hAng) * rad * 0.50)
            ctx.strokeStyle = "#FFFFFF"
            ctx.lineWidth = Math.max(7, width * 0.055)
            ctx.lineCap = "round"
            ctx.stroke()

            // Thick muted gray minute hand
            const mAng = ((root.minVal + root.secVal / 60.0) / 60.0) * Math.PI * 2 - Math.PI / 2
            ctx.beginPath()
            ctx.moveTo(cx, cy)
            ctx.lineTo(cx + Math.cos(mAng) * rad * 0.78, cy + Math.sin(mAng) * rad * 0.78)
            ctx.strokeStyle = "#9C9EA5"
            ctx.lineWidth = Math.max(6, width * 0.048)
            ctx.lineCap = "round"
            ctx.stroke()

            // Minimalist red orbiting second dot near rim
            const sAng = (root.secVal / 60.0) * Math.PI * 2 - Math.PI / 2
            ctx.beginPath()
            ctx.arc(cx + Math.cos(sAng) * rad * 0.96, cy + Math.sin(sAng) * rad * 0.96, Math.max(3.5, width * 0.025), 0, Math.PI * 2)
            ctx.fillStyle = "#D71921"
            ctx.fill()
        }
    }
}
