import QtQuick
import KraneNext

Item {
    id: root
    property bool checked: false
    property bool enabledControl: true
    signal toggled(bool value)

    implicitWidth: Theme.touchMode ? 54 : 44
    implicitHeight: Theme.touchMode ? 32 : 26

    opacity: enabledControl ? 1.0 : 0.45

    Rectangle {
        id: track
        anchors.fill: parent
        radius: height / 2
        color: root.checked ? Theme.primary : Theme.bgTrack
        border.width: 1
        border.color: root.checked ? Theme.primaryBorder : Theme.borderSubtle

        Behavior on color {
            ColorAnimation { duration: Theme.animFast; easing.type: Theme.easeOut }
        }

        Rectangle {
            id: knob
            width: track.height - 6
            height: track.height - 6
            radius: width / 2
            y: 3
            x: root.checked ? (track.width - width - 3) : 3
            color: Theme.textOnPrimary
            scale: switchMouse.pressed && Theme.motionActive ? 0.92 : 1.0

            Behavior on x {
                NumberAnimation {
                    duration: Theme.animFast
                    easing.type: Theme.easeSpring
                    easing.overshoot: Theme.springOvershoot * 0.65
                }
            }
            Behavior on scale {
                NumberAnimation { duration: Theme.animInstant; easing.type: Theme.easeOut }
            }
        }
    }

    MouseArea {
        id: switchMouse
        anchors.fill: parent
        anchors.margins: Theme.touchMode ? -8 : -6
        enabled: root.enabledControl
        cursorShape: Qt.PointingHandCursor
        onClicked: root.toggled(!root.checked)
    }
}
