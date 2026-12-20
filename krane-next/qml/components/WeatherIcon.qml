import QtQuick
import KraneNext

// Lightweight QML+SVG animated weather icon (zero WebEngine/HTML overhead on MT8183).
// Uses Qt.resolvedUrl("weather/...") so resources resolve cleanly under both Qt 6.5+
// QTP0001 (/qt/qml/) and legacy prefixes with NO_RESOURCE_TARGET_PATH.
// Supports all 10 weather conditions + static geometric QML fallback on load error.
Item {
    id: root
    property string condition: "scattered-clouds"
    property int size: 56
    property bool active: true
    property bool previewMode: false

    // Smart MT8183 ambient gating:
    // - "off": crisp static artwork (0 idle GPU/CPU repaints)
    // - "continuous": always animates while visible & desktop is uncovered
    // - "smart" (default): plays polished 3.2s motion bursts on appear/refresh/hover/tap
    //   and once every 22s, dropping idle bare-desktop xrender CPU near 0%.
    property bool burstActive: false
    readonly property string effectiveAmbient: previewMode ? "continuous" : Theme.ambientAnimations
    readonly property bool animRunning: root.active && root.visible && Theme.motionActive &&
        (previewMode || Theme.desktopActive) &&
        (effectiveAmbient === "continuous" || (effectiveAmbient === "smart" && burstActive))
    readonly property real s: Math.min(width, height) / 64.0

    function triggerBurst() {
        if (effectiveAmbient === "smart" && Theme.motionActive && root.visible && root.active) {
            burstActive = true
            burstStopTimer.restart()
        }
    }

    onConditionChanged: triggerBurst()
    onVisibleChanged: {
        if (visible) triggerBurst()
        else burstActive = false
    }
    Component.onCompleted: triggerBurst()

    Timer {
        id: burstStopTimer
        interval: 3200
        repeat: false
        onTriggered: root.burstActive = false
    }

    Timer {
        id: ambientCycleTimer
        interval: 22000
        repeat: true
        running: root.active && root.visible && Theme.motionActive && !root.previewMode &&
            Theme.desktopActive && root.effectiveAmbient === "smart"
        onTriggered: root.triggerBurst()
    }

    HoverHandler {
        onHoveredChanged: if (hovered) root.triggerBurst()
    }

    // Normalize both new 10-condition codes and legacy aliases
    readonly property string normCond: {
        const c = (condition || "").toLowerCase()
        if (c === "clear" || c === "sunny") return "clear"
        if (c === "few-clouds") return "few-clouds"
        if (c === "scattered-clouds" || c === "partly-cloudy") return "scattered-clouds"
        if (c === "broken-clouds") return "broken-clouds"
        if (c === "overcast" || c === "cloudy") return "overcast"
        if (c === "drizzle") return "drizzle"
        if (c === "rain" || c === "showers") return "rain"
        if (c === "thunderstorm") return "thunderstorm"
        if (c === "snow") return "snow"
        if (c === "fog" || c === "mist") return "fog"
        return "scattered-clouds"
    }

    readonly property bool hasSun: normCond === "clear" || normCond === "few-clouds" || normCond === "scattered-clouds" || normCond === "broken-clouds"
    readonly property bool hasCloud: normCond !== "clear"
    readonly property bool isMultiCloud: normCond === "broken-clouds" || normCond === "overcast"

    implicitWidth: size
    implicitHeight: size
    width: size
    height: size

    // Module-relative lookup fixes broken hardcoded qrc:/KraneNext/weather/ URLs
    function iconAsset(name) {
        return Qt.resolvedUrl("weather/" + name + ".svg")
    }

    readonly property bool svgUnavailable: (
        (sunCenterImg.visible && sunCenterImg.status === Image.Error) ||
        (sunSmallImg.visible && sunSmallImg.status === Image.Error) ||
        (cloudImg.visible && cloudImg.status === Image.Error)
    )

    Item {
        width: 64
        height: 64
        anchors.centerIn: parent
        scale: root.s
        transformOrigin: Item.Center

        // 1. CLEAR SKY: centered rotating sun rays
        Image {
            id: sunCenterImg
            visible: root.normCond === "clear"
            x: 0; y: 0; width: 64; height: 64
            source: root.iconAsset("sun-center")
            sourceSize: Qt.size(128, 128)
            smooth: true
            cache: true

            RotationAnimation on rotation {
                from: 0; to: 360
                duration: 18000
                loops: Animation.Infinite
                running: root.animRunning && sunCenterImg.visible
            }
        }

        // 2. SUN BEHIND CLOUDS (few-clouds, scattered-clouds, broken-clouds)
        Image {
            id: sunSmallImg
            visible: root.hasSun && root.normCond !== "clear"
            x: root.normCond === "few-clouds" ? 1 : (root.normCond === "broken-clouds" ? 8 : 3)
            y: root.normCond === "broken-clouds" ? 2 : 0
            width: root.normCond === "few-clouds" ? 44 : 38
            height: root.normCond === "few-clouds" ? 44 : 38
            opacity: root.normCond === "broken-clouds" ? 0.65 : 1.0
            source: root.iconAsset("sun-small")
            sourceSize: Qt.size(96, 96)
            smooth: true
            cache: true
            transformOrigin: Item.Center

            RotationAnimation on rotation {
                from: 0; to: 360
                duration: 20000
                loops: Animation.Infinite
                running: root.animRunning && sunSmallImg.visible
            }
        }

        // Secondary rear cloud layer for broken-clouds and overcast
        Image {
            id: backCloudImg
            visible: root.isMultiCloud
            x: -6
            y: -6
            width: 56
            height: 56
            opacity: root.normCond === "overcast" ? 0.58 : 0.45
            source: root.iconAsset("cloud-outline")
            sourceSize: Qt.size(112, 112)
            smooth: true
            cache: true

            transform: Translate { id: backCloudDrift; x: 0 }

            SequentialAnimation {
                running: root.animRunning && backCloudImg.visible
                loops: Animation.Infinite
                NumberAnimation { target: backCloudDrift; property: "x"; from: -1.8; to: 2.2; duration: 2400; easing.type: Easing.InOutSine }
                NumberAnimation { target: backCloudDrift; property: "x"; from: 2.2; to: -1.8; duration: 2400; easing.type: Easing.InOutSine }
            }
        }

        // Primary cloud body
        Image {
            id: cloudImg
            visible: root.hasCloud
            x: root.normCond === "few-clouds" ? 10 : (root.hasSun ? 5 : 0)
            y: root.normCond === "few-clouds" ? 11 : (root.hasSun ? 7 : (root.normCond === "overcast" ? 1 : -2))
            width: root.normCond === "few-clouds" ? 52 : 64
            height: root.normCond === "few-clouds" ? 52 : 64
            opacity: root.normCond === "fog" ? 0.85 : 1.0
            source: root.hasSun
                ? root.iconAsset("cloud-filled")
                : root.iconAsset("cloud-outline")
            sourceSize: Qt.size(128, 128)
            smooth: true
            cache: true

            transform: Translate { id: cloudFloat; y: 0 }

            SequentialAnimation {
                running: root.animRunning && cloudImg.visible
                loops: Animation.Infinite
                NumberAnimation { target: cloudFloat; property: "y"; from: 0; to: -2.0; duration: 1700; easing.type: Easing.InOutSine }
                NumberAnimation { target: cloudFloat; property: "y"; from: -2.0; to: 0; duration: 1700; easing.type: Easing.InOutSine }
            }
        }

        // 3. DRIZZLE (2 light droplets)
        Repeater {
            model: root.normCond === "drizzle" ? [
                { xPos: 22, delay: 0 },
                { xPos: 34, delay: 650 }
            ] : []
            delegate: Image {
                id: drizzleDrop
                required property var modelData
                x: modelData.xPos
                y: 45
                width: 9
                height: 9
                source: root.iconAsset("drop")
                sourceSize: Qt.size(20, 20)
                smooth: true
                cache: true
                opacity: root.animRunning ? 0.0 : 0.85

                transform: Translate { id: drizzleTrans; y: 0 }

                SequentialAnimation {
                    running: root.animRunning
                    loops: Animation.Infinite
                    PauseAnimation { duration: drizzleDrop.modelData.delay }
                    ParallelAnimation {
                        NumberAnimation { target: drizzleTrans; property: "y"; from: -1; to: 6; duration: 1650; easing.type: Easing.Linear }
                        SequentialAnimation {
                            NumberAnimation { target: drizzleDrop; property: "opacity"; from: 0.0; to: 0.9; duration: 300 }
                            NumberAnimation { target: drizzleDrop; property: "opacity"; from: 0.9; to: 0.0; duration: 1350 }
                        }
                    }
                }
            }
        }

        // 4. RAIN (3 staggered slanted raindrops)
        Repeater {
            model: root.normCond === "rain" ? [
                { xPos: 16, delay: 0 },
                { xPos: 26, delay: 420 },
                { xPos: 36, delay: 840 }
            ] : []
            delegate: Image {
                id: rainDrop
                required property var modelData
                x: modelData.xPos
                y: 46
                width: 12
                height: 12
                source: root.iconAsset("drop")
                sourceSize: Qt.size(24, 24)
                smooth: true
                cache: true
                opacity: root.animRunning ? 0.0 : 0.95

                transform: Translate { id: dropTrans; y: 0 }

                SequentialAnimation {
                    running: root.animRunning
                    loops: Animation.Infinite
                    PauseAnimation { duration: rainDrop.modelData.delay }
                    ParallelAnimation {
                        NumberAnimation { target: dropTrans; property: "y"; from: -2; to: 8; duration: 1250; easing.type: Easing.InQuad }
                        SequentialAnimation {
                            NumberAnimation { target: rainDrop; property: "opacity"; from: 0.0; to: 1.0; duration: 220 }
                            NumberAnimation { target: rainDrop; property: "opacity"; from: 1.0; to: 0.0; duration: 1030 }
                        }
                    }
                }
            }
        }

        // 5. SNOW (2 rotating snowflakes)
        Image {
            id: flakeX
            visible: root.normCond === "snow"
            x: 17; y: 46; width: 12; height: 12
            source: root.iconAsset("flake-x")
            sourceSize: Qt.size(24, 24)
            smooth: true
            cache: true
            opacity: root.animRunning ? 0.0 : 0.92
            transformOrigin: Item.Center
            transform: Translate { id: flakeXTrans; y: 0 }

            SequentialAnimation {
                running: root.animRunning && flakeX.visible
                loops: Animation.Infinite
                ParallelAnimation {
                    NumberAnimation { target: flakeXTrans; property: "y"; from: -2; to: 8; duration: 2300; easing.type: Easing.Linear }
                    NumberAnimation { target: flakeX; property: "rotation"; from: 0; to: 90; duration: 2300; easing.type: Easing.Linear }
                    SequentialAnimation {
                        NumberAnimation { target: flakeX; property: "opacity"; from: 0.0; to: 1.0; duration: 450 }
                        NumberAnimation { target: flakeX; property: "opacity"; from: 1.0; to: 0.0; duration: 1850 }
                    }
                }
            }
        }

        Image {
            id: flakePlus
            visible: root.normCond === "snow"
            x: 35; y: 46; width: 12; height: 12
            source: root.iconAsset("flake-plus")
            sourceSize: Qt.size(24, 24)
            smooth: true
            cache: true
            opacity: root.animRunning ? 0.0 : 0.92
            transformOrigin: Item.Center
            transform: Translate { id: flakePlusTrans; y: 0 }

            SequentialAnimation {
                running: root.animRunning && flakePlus.visible
                loops: Animation.Infinite
                PauseAnimation { duration: 1150 }
                ParallelAnimation {
                    NumberAnimation { target: flakePlusTrans; property: "y"; from: -2; to: 8; duration: 2300; easing.type: Easing.Linear }
                    NumberAnimation { target: flakePlus; property: "rotation"; from: 0; to: 90; duration: 2300; easing.type: Easing.Linear }
                    SequentialAnimation {
                        NumberAnimation { target: flakePlus; property: "opacity"; from: 0.0; to: 1.0; duration: 450 }
                        NumberAnimation { target: flakePlus; property: "opacity"; from: 1.0; to: 0.0; duration: 1850 }
                    }
                }
            }
        }

        // 6. THUNDERSTORM (lightning pulse + accompanying raindrop)
        Image {
            id: boltImg
            visible: root.normCond === "thunderstorm"
            x: 0; y: 0; width: 64; height: 64
            source: root.iconAsset("bolt")
            sourceSize: Qt.size(128, 128)
            smooth: true
            cache: true
            opacity: 0.95

            SequentialAnimation {
                running: root.animRunning && boltImg.visible
                loops: Animation.Infinite
                PauseAnimation { duration: 1700 }
                NumberAnimation { target: boltImg; property: "opacity"; to: 0.30; duration: 110 }
                NumberAnimation { target: boltImg; property: "opacity"; to: 1.0; duration: 85 }
                NumberAnimation { target: boltImg; property: "opacity"; to: 0.40; duration: 100 }
                NumberAnimation { target: boltImg; property: "opacity"; to: 0.95; duration: 120 }
                PauseAnimation { duration: 900 }
            }
        }

        // 7. MIST / FOG (horizontal drifting mist strokes)
        Image {
            id: mistImg
            visible: root.normCond === "fog"
            x: 0; y: 0; width: 64; height: 64
            source: root.iconAsset("mist")
            sourceSize: Qt.size(128, 128)
            smooth: true
            cache: true
            opacity: 0.88
            transform: Translate { id: mistDrift; x: 0 }

            SequentialAnimation {
                running: root.animRunning && mistImg.visible
                loops: Animation.Infinite
                ParallelAnimation {
                    NumberAnimation { target: mistDrift; property: "x"; from: -2.2; to: 2.2; duration: 2200; easing.type: Easing.InOutSine }
                    NumberAnimation { target: mistImg; property: "opacity"; from: 0.55; to: 0.95; duration: 2200; easing.type: Easing.InOutSine }
                }
                ParallelAnimation {
                    NumberAnimation { target: mistDrift; property: "x"; from: 2.2; to: -2.2; duration: 2200; easing.type: Easing.InOutSine }
                    NumberAnimation { target: mistImg; property: "opacity"; from: 0.95; to: 0.55; duration: 2200; easing.type: Easing.InOutSine }
                }
            }
        }

        // 8. PURE-QML STATIC VECTOR FALLBACK (only visible if an SVG fails to load)
        Item {
            visible: root.svgUnavailable
            anchors.fill: parent

            // Sun disc fallback
            Rectangle {
                visible: root.hasSun
                x: root.normCond === "clear" ? 18 : 10
                y: root.normCond === "clear" ? 18 : 12
                width: root.normCond === "clear" ? 28 : 22
                height: width
                radius: width / 2
                color: Theme.primary
            }

            // Geometric flat cloud fallback
            Rectangle {
                visible: root.hasCloud
                x: 12; y: 28
                width: 40; height: 18; radius: 9
                color: Theme.textPrimary
            }
            Rectangle {
                visible: root.hasCloud
                x: 20; y: 20
                width: 22; height: 22; radius: 11
                color: Theme.textPrimary
            }

            // Precipitation bars fallback
            Row {
                visible: root.normCond === "rain" || root.normCond === "drizzle" || root.normCond === "thunderstorm"
                anchors.horizontalCenter: parent.horizontalCenter
                y: 49
                spacing: 6
                Repeater {
                    model: root.normCond === "drizzle" ? 2 : 3
                    Rectangle { width: 3; height: 8; radius: 1.5; color: Theme.primary }
                }
            }

            // Snow dots fallback
            Row {
                visible: root.normCond === "snow"
                anchors.horizontalCenter: parent.horizontalCenter
                y: 50
                spacing: 7
                Repeater {
                    model: 3
                    Rectangle { width: 5; height: 5; radius: 2.5; color: Theme.textSecondary }
                }
            }

            // Fog lines fallback
            Column {
                visible: root.normCond === "fog"
                anchors.horizontalCenter: parent.horizontalCenter
                y: 48
                spacing: 3
                Rectangle { width: 28; height: 2; radius: 1; color: Theme.textSecondary }
                Rectangle { width: 20; height: 2; radius: 1; color: Theme.textMuted; anchors.horizontalCenter: parent.horizontalCenter }
            }
        }
    }
}
