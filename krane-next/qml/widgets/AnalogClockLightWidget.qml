import QtQuick
import KraneNext

// Reference G1: White circular analog clock with perimeter ticks, black hands, and red second hand.
// Uses static scene-graph ticks and GPU-rotated Rectangle hands to avoid per-second Canvas
// repaints and CPU->GPU texture uploads on Mali/Panfrost.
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
    }

    Component.onCompleted: syncTime()
    onVisibleChanged: {
        if (visible && Theme.desktopActive) syncTime()
    }

    Connections {
        target: Theme
        function onDesktopActiveChanged() {
            if (root.visible && Theme.desktopActive) root.syncTime()
        }
    }

    Timer {
        interval: 1000
        repeat: true
        running: root.visible && Theme.desktopActive
        onTriggered: root.syncTime()
    }

    Item {
        id: dial
        anchors.fill: parent
        readonly property real rad: Math.min(width, height) * 0.45

        // Static 60 tick marks around perimeter (zero per-second repaints)
        Repeater {
            model: 60

            Rectangle {
                id: tickRect
                required property int index
                readonly property bool isMajor: (tickRect.index % 5 === 0)
                readonly property real tickLen: tickRect.isMajor ? dial.rad * 0.15 : dial.rad * 0.08
                width: tickRect.isMajor ? 2.0 : 1.1
                height: tickRect.tickLen
                radius: tickRect.width / 2
                color: tickRect.isMajor ? "#151618" : "#62666E"
                x: (dial.width - tickRect.width) / 2
                y: dial.height / 2 - dial.rad
                antialiasing: true
                transform: Rotation {
                    origin.x: tickRect.width / 2
                    origin.y: dial.rad
                    angle: tickRect.index * 6
                }
            }
        }

        // Hour hand
        Rectangle {
            id: hourHand
            readonly property real handLen: dial.rad * 0.48
            width: 3.2
            height: hourHand.handLen + hourHand.width
            radius: hourHand.width / 2
            color: "#151618"
            x: (dial.width - hourHand.width) / 2
            y: dial.height / 2 - hourHand.handLen - hourHand.width / 2
            antialiasing: true
            transform: Rotation {
                origin.x: hourHand.width / 2
                origin.y: hourHand.handLen + hourHand.width / 2
                angle: ((root.hourVal + root.minVal / 60.0) / 12.0) * 360.0
            }
        }

        // Minute hand
        Rectangle {
            id: minuteHand
            readonly property real handLen: dial.rad * 0.68
            width: 2.6
            height: minuteHand.handLen + minuteHand.width
            radius: minuteHand.width / 2
            color: "#151618"
            x: (dial.width - minuteHand.width) / 2
            y: dial.height / 2 - minuteHand.handLen - minuteHand.width / 2
            antialiasing: true
            transform: Rotation {
                origin.x: minuteHand.width / 2
                origin.y: minuteHand.handLen + minuteHand.width / 2
                angle: ((root.minVal + root.secVal / 60.0) / 60.0) * 360.0
            }
        }

        // Red second hand with counterweight and prominent red dot
        Item {
            id: secondHandGroup
            anchors.fill: parent
            transform: Rotation {
                origin.x: dial.width / 2
                origin.y: dial.height / 2
                angle: (root.secVal / 60.0) * 360.0
            }

            Rectangle {
                width: 1.6
                height: dial.rad * 0.94
                radius: 0.8
                color: "#D71921"
                x: (secondHandGroup.width - width) / 2
                y: secondHandGroup.height / 2 - dial.rad * 0.78
                antialiasing: true
            }

            Rectangle {
                width: 7.2
                height: 7.2
                radius: 3.6
                color: "#D71921"
                x: (secondHandGroup.width - width) / 2
                y: secondHandGroup.height / 2 - dial.rad * 0.56 - height / 2
                antialiasing: true
            }
        }

        // Center cap
        Rectangle {
            width: 5.6
            height: 5.6
            radius: 2.8
            color: "#151618"
            anchors.centerIn: parent
            antialiasing: true
        }
    }
}
