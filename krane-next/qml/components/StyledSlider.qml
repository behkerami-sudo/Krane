import QtQuick
import QtQuick.Controls.Basic
import KraneNext

Row {
    id: root
    property string iconName: ""
    property real value: 0
    property real from: 0
    property real to: 100
    property string suffix: "%"
    property bool muted: false
    signal userMoved(real newValue)
    signal iconClicked()

    height: Theme.touchMode ? 42 : 36
    spacing: 10

    Rectangle {
        width: Theme.touchMode ? 38 : 32
        height: Theme.touchMode ? 38 : 32
        radius: width / 2
        anchors.verticalCenter: parent.verticalCenter
        color: iconMouse.containsMouse ? Theme.bgSurfaceHover : "transparent"

        AppIcon {
            anchors.centerIn: parent
            iconName: root.iconName
            size: 18
            opacity: root.muted ? 0.55 : 1.0
        }

        MouseArea {
            id: iconMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.iconClicked()
        }
    }

    Slider {
        id: slider
        anchors.verticalCenter: parent.verticalCenter
        width: Math.max(80, root.width - (Theme.touchMode ? 94 : 84))
        height: Theme.touchMode ? 38 : 30
        from: root.from
        to: root.to
        onMoved: root.userMoved(value)

        // Keep binding intact after programmatic updates or backend rejection rollbacks
        Binding {
            target: slider
            property: "value"
            value: root.value
            when: !slider.pressed
        }

        background: Rectangle {
            x: slider.leftPadding
            y: slider.topPadding + slider.availableHeight / 2 - height / 2
            implicitWidth: 160
            implicitHeight: Theme.touchMode ? 7 : 5
            width: slider.availableWidth
            height: implicitHeight
            radius: height / 2
            color: "#33FFFFFF"

            Rectangle {
                width: slider.visualPosition * parent.width
                height: parent.height
                radius: height / 2
                color: root.muted ? Theme.textMuted : Theme.primary
            }
        }

        handle: Rectangle {
            x: slider.leftPadding + slider.visualPosition * (slider.availableWidth - width)
            y: slider.topPadding + slider.availableHeight / 2 - height / 2
            implicitWidth: Theme.touchMode ? 20 : 15
            implicitHeight: Theme.touchMode ? 20 : 15
            radius: width / 2
            color: "#FFFFFF"
            border.width: 2
            border.color: root.muted ? Theme.textMuted : Theme.primary
            scale: slider.pressed ? 1.15 : 1.0

            Behavior on scale {
                NumberAnimation { duration: Theme.animFast }
            }
        }
    }

    Text {
        anchors.verticalCenter: parent.verticalCenter
        width: 38
        horizontalAlignment: Text.AlignRight
        text: Math.round(slider.pressed ? slider.value : root.value) + root.suffix
        color: Theme.textSecondary
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontXs
    }
}
