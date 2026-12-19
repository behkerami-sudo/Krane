import QtQuick
import KraneNext

// GPU-friendly animated weather icon built from static SVG layers matching
// the user-provided single-stroke rounded lavender icon set.
// All animations pause completely when hidden, inactive, or Reduce Motion is enabled.
Item {
    id: root
    property string condition: "partly-cloudy" // clear | partly-cloudy | cloudy | rain | thunderstorm | snow | fog
    property int size: 56
    property bool active: true

    readonly property bool animRunning: root.active && root.visible && Theme.motionActive
    readonly property real s: Math.min(width, height) / 64.0

    implicitWidth: size
    implicitHeight: size
    width: size
    height: size

    function iconAsset(name) {
        return "qrc:/KraneNext/weather/" + name + ".svg"
    }

    Item {
        width: 64
        height: 64
        anchors.centerIn: parent
        scale: root.s
        transformOrigin: Item.Center

        // 1. CLEAR / SUNNY (rotating rays)
        Image {
            id: sunCenterImg
            visible: root.condition === "clear"
            x: 0; y: 0; width: 64; height: 64
            source: root.iconAsset("sun-center")
            sourceSize: Qt.size(128, 128)
            smooth: true
            cache: true

            RotationAnimation on rotation {
                from: 0; to: 360
                duration: 14000
                loops: Animation.Infinite
                running: root.animRunning && sunCenterImg.visible
            }
        }

        // 2. PARTLY CLOUDY: offset sun behind floating cloud
        Image {
            id: sunSmallImg
            visible: root.condition === "partly-cloudy"
            x: 0; y: 0; width: 40; height: 40
            source: root.iconAsset("sun-small")
            sourceSize: Qt.size(80, 80)
            smooth: true
            cache: true
            transformOrigin: Item.Center

            RotationAnimation on rotation {
                from: 0; to: 360
                duration: 14000
                loops: Animation.Infinite
                running: root.animRunning && sunSmallImg.visible
            }
        }

        // Cloud body (uses occluded filled cloud for partly-cloudy, pure outline for all other cloudy states)
        Image {
            id: cloudImg
            visible: root.condition !== "clear"
            x: root.condition === "partly-cloudy" ? 5 : 0
            y: root.condition === "partly-cloudy" ? 6 : (root.condition === "cloudy" ? 0 : -2)
            width: 64; height: 64
            source: root.condition === "partly-cloudy"
                ? root.iconAsset("cloud-filled")
                : root.iconAsset("cloud-outline")
            sourceSize: Qt.size(128, 128)
            smooth: true
            cache: true

            transform: Translate { id: cloudFloat; y: 0 }

            SequentialAnimation {
                running: root.animRunning && cloudImg.visible
                loops: Animation.Infinite
                NumberAnimation { target: cloudFloat; property: "y"; from: 0; to: -2.2; duration: 1500; easing.type: Easing.InOutSine }
                NumberAnimation { target: cloudFloat; property: "y"; from: -2.2; to: 0; duration: 1500; easing.type: Easing.InOutSine }
            }
        }

        // 3. RAIN: 3 staggered falling slanted raindrops
        Repeater {
            model: root.condition === "rain" ? [
                { xPos: 17, delay: 0 },
                { xPos: 27, delay: 450 },
                { xPos: 37, delay: 900 }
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
                opacity: root.animRunning ? 0.0 : 0.9

                transform: Translate { id: dropTrans; y: 0 }

                SequentialAnimation {
                    running: root.animRunning
                    loops: Animation.Infinite
                    PauseAnimation { duration: rainDrop.modelData.delay }
                    ParallelAnimation {
                        NumberAnimation { target: dropTrans; property: "y"; from: -2; to: 7; duration: 1400; easing.type: Easing.InQuad }
                        SequentialAnimation {
                            NumberAnimation { target: rainDrop; property: "opacity"; from: 0.0; to: 1.0; duration: 280 }
                            NumberAnimation { target: rainDrop; property: "opacity"; from: 1.0; to: 0.0; duration: 1120 }
                        }
                    }
                }
            }
        }

        // 4. SNOW: 2 rotating falling snowflakes (exact X and + geometry)
        Image {
            id: flakeX
            visible: root.condition === "snow"
            x: 17; y: 46; width: 12; height: 12
            source: root.iconAsset("flake-x")
            sourceSize: Qt.size(24, 24)
            smooth: true
            cache: true
            opacity: root.animRunning ? 0.0 : 0.9
            transformOrigin: Item.Center

            transform: Translate { id: flakeXTrans; y: 0 }

            SequentialAnimation {
                running: root.animRunning && flakeX.visible
                loops: Animation.Infinite
                ParallelAnimation {
                    NumberAnimation { target: flakeXTrans; property: "y"; from: -2; to: 7; duration: 2400; easing.type: Easing.Linear }
                    NumberAnimation { target: flakeX; property: "rotation"; from: 0; to: 90; duration: 2400; easing.type: Easing.Linear }
                    SequentialAnimation {
                        NumberAnimation { target: flakeX; property: "opacity"; from: 0.0; to: 1.0; duration: 480 }
                        NumberAnimation { target: flakeX; property: "opacity"; from: 1.0; to: 0.0; duration: 1920 }
                    }
                }
            }
        }

        Image {
            id: flakePlus
            visible: root.condition === "snow"
            x: 35; y: 46; width: 12; height: 12
            source: root.iconAsset("flake-plus")
            sourceSize: Qt.size(24, 24)
            smooth: true
            cache: true
            opacity: root.animRunning ? 0.0 : 0.9
            transformOrigin: Item.Center

            transform: Translate { id: flakePlusTrans; y: 0 }

            SequentialAnimation {
                running: root.animRunning && flakePlus.visible
                loops: Animation.Infinite
                PauseAnimation { duration: 1200 }
                ParallelAnimation {
                    NumberAnimation { target: flakePlusTrans; property: "y"; from: -2; to: 7; duration: 2400; easing.type: Easing.Linear }
                    NumberAnimation { target: flakePlus; property: "rotation"; from: 0; to: 90; duration: 2400; easing.type: Easing.Linear }
                    SequentialAnimation {
                        NumberAnimation { target: flakePlus; property: "opacity"; from: 0.0; to: 1.0; duration: 480 }
                        NumberAnimation { target: flakePlus; property: "opacity"; from: 1.0; to: 0.0; duration: 1920 }
                    }
                }
            }
        }

        // 5. THUNDERSTORM: subtle lightning pulse + single raindrop
        Image {
            id: boltImg
            visible: root.condition === "thunderstorm"
            x: 0; y: 0; width: 64; height: 64
            source: root.iconAsset("bolt")
            sourceSize: Qt.size(128, 128)
            smooth: true
            cache: true
            opacity: 0.92

            SequentialAnimation {
                running: root.animRunning && boltImg.visible
                loops: Animation.Infinite
                PauseAnimation { duration: 1800 }
                NumberAnimation { target: boltImg; property: "opacity"; to: 0.35; duration: 120 }
                NumberAnimation { target: boltImg; property: "opacity"; to: 1.0; duration: 90 }
                NumberAnimation { target: boltImg; property: "opacity"; to: 0.45; duration: 110 }
                NumberAnimation { target: boltImg; property: "opacity"; to: 0.95; duration: 140 }
                PauseAnimation { duration: 900 }
            }
        }

        // 6. FOG / MIST: soft drifting horizontal mist strokes + dot
        Image {
            id: mistImg
            visible: root.condition === "fog"
            x: 0; y: 0; width: 64; height: 64
            source: root.iconAsset("mist")
            sourceSize: Qt.size(128, 128)
            smooth: true
            cache: true
            opacity: 0.85

            transform: Translate { id: mistDrift; x: 0 }

            SequentialAnimation {
                running: root.animRunning && mistImg.visible
                loops: Animation.Infinite
                ParallelAnimation {
                    NumberAnimation { target: mistDrift; property: "x"; from: -2.0; to: 2.0; duration: 2200; easing.type: Easing.InOutSine }
                    NumberAnimation { target: mistImg; property: "opacity"; from: 0.55; to: 0.95; duration: 2200; easing.type: Easing.InOutSine }
                }
                ParallelAnimation {
                    NumberAnimation { target: mistDrift; property: "x"; from: 2.0; to: -2.0; duration: 2200; easing.type: Easing.InOutSine }
                    NumberAnimation { target: mistImg; property: "opacity"; from: 0.95; to: 0.55; duration: 2200; easing.type: Easing.InOutSine }
                }
            }
        }
    }
}
