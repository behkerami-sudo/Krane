import QtQuick
import KraneNext

// Reference C3: Dark circular minimalist analog clock with thick hands and red second dot.
// Uses GPU-rotated Rectangle primitives to avoid per-second Canvas repaints and texture uploads.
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
        readonly property real rad: Math.min(width, height) * 0.41

        // Thick white hour hand
        Rectangle {
            id: hourHand
            readonly property real handLen: dial.rad * 0.50
            width: Math.max(7, dial.width * 0.055)
            height: hourHand.handLen + hourHand.width
            radius: hourHand.width / 2
            color: "#FFFFFF"
            x: (dial.width - hourHand.width) / 2
            y: dial.height / 2 - hourHand.handLen - hourHand.width / 2
            antialiasing: true
            transform: Rotation {
                origin.x: hourHand.width / 2
                origin.y: hourHand.handLen + hourHand.width / 2
                angle: ((root.hourVal + root.minVal / 60.0) / 12.0) * 360.0
            }
        }

        // Thick muted gray minute hand
        Rectangle {
            id: minuteHand
            readonly property real handLen: dial.rad * 0.78
            width: Math.max(6, dial.width * 0.048)
            height: minuteHand.handLen + minuteHand.width
            radius: minuteHand.width / 2
            color: "#9C9EA5"
            x: (dial.width - minuteHand.width) / 2
            y: dial.height / 2 - minuteHand.handLen - minuteHand.width / 2
            antialiasing: true
            transform: Rotation {
                origin.x: minuteHand.width / 2
                origin.y: minuteHand.handLen + minuteHand.width / 2
                angle: ((root.minVal + root.secVal / 60.0) / 60.0) * 360.0
            }
        }

        // Minimalist red orbiting second dot near rim
        Item {
            id: secondDotGroup
            anchors.fill: parent
            transform: Rotation {
                origin.x: dial.width / 2
                origin.y: dial.height / 2
                angle: (root.secVal / 60.0) * 360.0
            }

            Rectangle {
                readonly property real dotRad: Math.max(3.5, dial.width * 0.025)
                width: dotRad * 2
                height: dotRad * 2
                radius: dotRad
                color: "#D71921"
                x: (secondDotGroup.width - width) / 2
                y: secondDotGroup.height / 2 - dial.rad * 0.96 - dotRad
                antialiasing: true
            }
        }
    }
}
