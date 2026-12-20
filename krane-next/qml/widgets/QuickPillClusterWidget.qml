import QtQuick
import KraneNext

// Reusable Nothing-style 2x2 pill/circle/square toggle cluster widget.
// Accurately reproduces ALL 14 quick-toggle clusters from the reference image:
//   power_data (B1), qr_torch (A2), media_privacy (C2), capture (H2),
//   dim_share (A3), bt_data (G3), conn_mini (I3), hotspot_wifi (A4),
//   weather_dark (D4), night_remote (E5), calc_saver (H5), home_nfc (I5),
//   share_bedtime (D6), sunny_remote (G6).
RefTile {
    id: root
    widgetId: "quick_cluster"
    sizePreset: "small"
    shape: "cluster"
    tone: "light"

    property string preset: "power_data"

    // Local toggle state for cosmetic/auxiliary toggles without hardware daemons
    property bool localTorch: false
    property bool localExtraDim: false
    property bool localBedtime: false
    property bool localSaver: false
    property bool localDataSaver: false
    property bool localNfc: false
    property bool localHotspot: false
    property bool localMobileData: false
    property bool localNearby: false
    property bool localCameraOff: true

    readonly property int gap: 12
    readonly property int cell: Math.floor((width - gap) / 2)

    function handleAction(action) {
        if (action === "wifi") { if (networkService.available) networkService.toggleWifi() }
        else if (action === "bt") { if (bluetoothService.available) bluetoothService.togglePower() }
        else if (action === "dnd") configService.doNotDisturb = !configService.doNotDisturb
        else if (action === "dark") configService.colorMode = (configService.colorMode === "dark" ? "light" : "dark")
        else if (action === "rotate") { if (displayService.available) displayService.toggleAutoRotate() }
        else if (action === "mute") { if (audioService.available) audioService.toggleMute() }
        else if (action === "settings") shellState.openSettings("appearance")
        else if (action === "control") shellState.togglePopup("control-center")
        else if (action === "weather") shellState.openSettings("weather")
        else if (action === "terminal") appIndex.launchCommand("qterminal")
        else if (action === "calc") shellState.togglePopup("command-palette")
        else if (action === "torch") root.localTorch = !root.localTorch
        else if (action === "extradim") root.localExtraDim = !root.localExtraDim
        else if (action === "bedtime") root.localBedtime = !root.localBedtime
        else if (action === "saver") root.localSaver = !root.localSaver
        else if (action === "datasaver") root.localDataSaver = !root.localDataSaver
        else if (action === "nfc") root.localNfc = !root.localNfc
        else if (action === "hotspot") root.localHotspot = !root.localHotspot
        else if (action === "mobile") root.localMobileData = !root.localMobileData
        else if (action === "nearby") root.localNearby = !root.localNearby
        else if (action === "camoff") root.localCameraOff = !root.localCameraOff
        else if (action === "kbd") { if (keyboardService.available) keyboardService.toggle() }
    }

    // Slot builder: each item defines x,y,w,h (in 0..1 half-cells), shape, tone, icon, label, sub, action
    readonly property var slots: {
        const p = root.preset
        const hi = weatherService.hasData ? weatherService.displayHigh : 35
        const lo = weatherService.hasData ? weatherService.displayLow : 16
        const cond = weatherService.hasData ? weatherService.conditionLabel : "Sunny"

        if (p === "qr_torch") {
            return [
                { gx: 0, gy: 0, gw: 1, gh: 1, sh: "square", t: "dark", ic: "qr", lbl: "", act: "control" },
                { gx: 1, gy: 0, gw: 1, gh: 1, sh: "circle", t: "red", ic: "dnd", lbl: "Do not Disturb", smallLbl: true, act: "dnd" },
                { gx: 0, gy: 1, gw: 2, gh: 1, sh: "pill", t: root.localTorch ? "dark" : "light", ic: "torch", lbl: "Torch", act: "torch" }
            ]
        }
        if (p === "media_privacy") {
            return [
                { gx: 0, gy: 0, gw: 1, gh: 1, sh: "circle", t: "light", ic: "cast", lbl: "", act: "control" },
                { gx: 1, gy: 0, gw: 1, gh: 1, sh: "square", t: "dark", ic: "terminal", lbl: "", act: "terminal" },
                { gx: 0, gy: 1, gw: 1, gh: 1, sh: "circle", t: "light", ic: "drop", lbl: "", act: "dark" },
                { gx: 1, gy: 1, gw: 1, gh: 1, sh: "square", t: "red", ic: "camera-off", lbl: "Camera access", smallLbl: true, act: "camoff" }
            ]
        }
        if (p === "capture") {
            return [
                { gx: 0, gy: 0, gw: 1, gh: 1, sh: "circle", t: "light", ic: "focus", lbl: "", act: "control" },
                { gx: 1, gy: 0, gw: 1, gh: 1, sh: "circle", t: "light", ic: "extra-dim", lbl: "", act: "extradim" },
                { gx: 0, gy: 1, gw: 1, gh: 1, sh: "circle", t: "dark", ic: "video", lbl: "", act: "control" },
                { gx: 1, gy: 1, gw: 1, gh: 1, sh: "circle", t: "dark", ic: "mic-off", lbl: "", act: "mute" }
            ]
        }
        if (p === "dim_share") {
            return [
                { gx: 0, gy: 0, gw: 2, gh: 1, sh: "pill", t: root.localExtraDim ? "dark" : "light", ic: "extra-dim", lbl: "Extra Dim", act: "extradim" },
                { gx: 0, gy: 1, gw: 2, gh: 1, sh: "pill", t: "dark", ic: "nearby", lbl: "Nearby Share", act: "nearby" }
            ]
        }
        if (p === "bt_data") {
            return [
                { gx: 0, gy: 0, gw: 2, gh: 1, sh: "pill", t: "dark", ic: "bluetooth", lbl: "Bluetooth", act: "bt" },
                { gx: 0, gy: 1, gw: 2, gh: 1, sh: "pill", t: root.localMobileData ? "dark" : "light", ic: "mobile-data", lbl: "Mobile Data", act: "mobile" }
            ]
        }
        if (p === "conn_mini") {
            return [
                { gx: 0, gy: 0, gw: 1, gh: 1, sh: "square", t: "light", ic: "silent", lbl: "", act: "mute" },
                { gx: 1, gy: 0, gw: 1, gh: 1, sh: "circle", t: "light", ic: "clock-mini", lbl: "", act: "settings" },
                { gx: 0, gy: 1, gw: 1, gh: 1, sh: "circle", t: "light", ic: "wifi-half", lbl: "", act: "wifi" },
                { gx: 1, gy: 1, gw: 1, gh: 1, sh: "circle", t: "dark", ic: "battery-ring", lbl: "", act: "saver" }
            ]
        }
        if (p === "hotspot_wifi") {
            return [
                { gx: 0, gy: 0, gw: 2, gh: 1, sh: "pill", t: "dark", ic: "hotspot", lbl: "Hotspot", act: "hotspot" },
                { gx: 0, gy: 1, gw: 1, gh: 1, sh: "circle", t: "light", ic: "wifi-half", lbl: "", act: "wifi" },
                { gx: 1, gy: 1, gw: 1, gh: 1, sh: "square", t: "light", ic: "terminal", lbl: "", act: "terminal" }
            ]
        }
        if (p === "weather_dark") {
            return [
                { gx: 0, gy: 0, gw: 1, gh: 1, sh: "circle", t: "light", ic: "", txtLines: "L " + lo + "°\nH " + hi + "°", act: "weather" },
                { gx: 1, gy: 0, gw: 1, gh: 1, sh: "circle", t: "dark", ic: "airplane", lbl: "", act: "wifi" },
                { gx: 0, gy: 1, gw: 2, gh: 1, sh: "pill", t: "dark", ic: "dark-mode", lbl: "Dark mode", act: "dark" }
            ]
        }
        if (p === "night_remote") {
            return [
                { gx: 0, gy: 0, gw: 1, gh: 1, sh: "circle", t: "light", ic: "moon", lbl: "", act: "bedtime" },
                { gx: 1, gy: 0, gw: 1, gh: 1, sh: "circle", t: "light", ic: "equalizer", lbl: "", act: "control" },
                { gx: 0, gy: 1, gw: 1, gh: 1, sh: "circle", t: "dark", ic: "location", lbl: "", act: "weather" },
                { gx: 1, gy: 1, gw: 1, gh: 1, sh: "circle", t: "dark", ic: "remote", lbl: "", act: "kbd" }
            ]
        }
        if (p === "calc_saver") {
            return [
                { gx: 0, gy: 0, gw: 2, gh: 1, sh: "pill", t: "light", ic: "calculator", lbl: "Calculator", act: "calc" },
                { gx: 0, gy: 1, gw: 2, gh: 1, sh: "pill", t: root.localSaver ? "dark" : "light", ic: "battery-saver", lbl: "Battery Saver", act: "saver" }
            ]
        }
        if (p === "home_nfc") {
            return [
                { gx: 0, gy: 0, gw: 2, gh: 1, sh: "pill", t: "light", ic: "home", lbl: "Home Controls", act: "control" },
                { gx: 0, gy: 1, gw: 2, gh: 1, sh: "pill", t: "dark", ic: "nfc", lbl: "NFC", act: "nfc" }
            ]
        }
        if (p === "share_bedtime") {
            return [
                { gx: 0, gy: 0, gw: 1, gh: 1, sh: "circle", t: "dark", ic: "nearby", lbl: "", act: "nearby" },
                { gx: 1, gy: 0, gw: 1, gh: 1, sh: "circle", t: "light", ic: "record", lbl: "", act: "control" },
                { gx: 0, gy: 1, gw: 2, gh: 1, sh: "pill", t: root.localBedtime ? "dark" : "light", ic: "bedtime", lbl: "Bedtime mode", act: "bedtime" }
            ]
        }
        if (p === "sunny_remote") {
            return [
                { gx: 0, gy: 0, gw: 2, gh: 1, sh: "pill", t: "dark", ic: "sun-dot", lbl: cond.length > 10 ? "Sunny" : cond, act: "weather" },
                { gx: 0, gy: 1, gw: 2, gh: 1, sh: "pill", t: "dark", ic: "remote", lbl: "TV remote", act: "kbd" }
            ]
        }
        // Default: power_data (B1)
        return [
            { gx: 0, gy: 0, gw: 1, gh: 1, sh: "circle", t: "dark", ic: "battery-saver", lbl: "", act: "saver" },
            { gx: 1, gy: 0, gw: 1, gh: 1, sh: "circle", t: "dark", ic: "cast", lbl: "", act: "control" },
            { gx: 0, gy: 1, gw: 2, gh: 1, sh: "pill", t: root.localDataSaver ? "dark" : "light", ic: "data-saver", lbl: "Data saver", act: "datasaver" }
        ]
    }

    Repeater {
        model: root.slots
        delegate: Rectangle {
            id: slotItem
            required property var modelData
            readonly property bool isPill: modelData.sh === "pill"
            readonly property bool isCircle: modelData.sh === "circle"
            readonly property color fg: modelData.t === "light" ? "#151618" : "#FFFFFF"

            x: modelData.gx * (root.cell + root.gap)
            y: modelData.gy * (root.cell + root.gap)
            width: modelData.gw === 2 ? root.width : root.cell
            height: root.cell
            radius: (isPill || isCircle) ? (Math.min(width, height) / 2) : 18
            color: modelData.t === "dark" ? "#1B1B1D" : (modelData.t === "red" ? "#D71921" : "#FFFFFF")
            border.width: modelData.t === "light" ? 1 : 0
            border.color: "#E2E5EB"
            scale: slotTap.pressed ? 0.96 : 1.0

            Behavior on scale { NumberAnimation { duration: Theme.animInstant } }

            // Mini analog clock glyph for conn_mini top-right slot
            Canvas {
                visible: slotItem.modelData.ic === "clock-mini"
                anchors.fill: parent
                renderStrategy: Canvas.Cooperative
                antialiasing: true
                onPaint: {
                    const ctx = getContext("2d")
                    const cx = width / 2; const cy = height / 2
                    ctx.strokeStyle = "#151618"; ctx.lineCap = "round"
                    ctx.lineWidth = 3.2
                    ctx.beginPath(); ctx.moveTo(cx, cy); ctx.lineTo(cx - 8, cy - 5); ctx.stroke()
                    ctx.strokeStyle = "#8D9098"; ctx.lineWidth = 2.6
                    ctx.beginPath(); ctx.moveTo(cx, cy); ctx.lineTo(cx + 12, cy - 7); ctx.stroke()
                    ctx.fillStyle = "#D71921"
                    ctx.beginPath(); ctx.arc(cx - 12, cy + 12, 2.2, 0, Math.PI * 2); ctx.fill()
                }
            }

            // Text-only L/H mini temperature circle for weather_dark
            Text {
                visible: (slotItem.modelData.txtLines || "").length > 0
                anchors.centerIn: parent
                horizontalAlignment: Text.AlignHCenter
                text: slotItem.modelData.txtLines || ""
                color: "#33363E"
                font.family: Theme.fontFamily
                font.pixelSize: 10
                font.weight: Font.Medium
                lineHeight: 1.25
            }

            // Horizontal pill layout (icon left, label middle)
            Row {
                visible: slotItem.isPill
                anchors.verticalCenter: parent.verticalCenter
                anchors.left: parent.left
                anchors.leftMargin: 16
                spacing: 10

                DotMatrixGlyph {
                    visible: slotItem.modelData.ic === "sun-dot"
                    kind: "sun-burst"
                    dotColor: "#FFFFFF"
                    size: 20
                    anchors.verticalCenter: parent.verticalCenter
                }
                GlyphIcon {
                    visible: slotItem.modelData.ic !== "sun-dot" && (slotItem.modelData.ic || "").length > 0
                    name: slotItem.modelData.ic || "wifi"
                    iconColor: slotItem.fg
                    size: 19
                    strokeWidth: 1.7
                    anchors.verticalCenter: parent.verticalCenter
                }
                Text {
                    text: slotItem.modelData.lbl || ""
                    color: slotItem.modelData.t === "light" ? "#3A3D45" : "#E6E8EE"
                    font.family: Theme.fontFamily
                    font.pixelSize: 11
                    font.weight: Font.Normal
                    anchors.verticalCenter: parent.verticalCenter
                }
            }

            // Single circle/square layout (centered icon, optional micro label underneath)
            Column {
                visible: !slotItem.isPill && slotItem.modelData.ic !== "clock-mini" && (slotItem.modelData.txtLines || "").length === 0
                anchors.centerIn: parent
                spacing: 3

                GlyphIcon {
                    anchors.horizontalCenter: parent.horizontalCenter
                    name: slotItem.modelData.ic || "wifi"
                    iconColor: slotItem.fg
                    size: slotItem.modelData.smallLbl ? 18 : 22
                    strokeWidth: 1.7
                }
                Text {
                    visible: (slotItem.modelData.lbl || "").length > 0
                    anchors.horizontalCenter: parent.horizontalCenter
                    horizontalAlignment: Text.AlignHCenter
                    width: slotItem.width - 8
                    text: slotItem.modelData.lbl || ""
                    color: slotItem.modelData.t === "red" ? "#FFE4E6" : slotItem.fg
                    font.family: Theme.fontFamily
                    font.pixelSize: 8
                    lineHeight: 1.05
                    wrapMode: Text.WordWrap
                }
            }

            MouseArea {
                id: slotTap
                anchors.fill: parent
                enabled: !root.editMode
                cursorShape: Qt.PointingHandCursor
                onClicked: root.handleAction(slotItem.modelData.act || "")
            }
        }
    }
}
