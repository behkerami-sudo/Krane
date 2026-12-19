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

    height: 36
    spacing: 10

    Rectangle {
        width: 30
        height: 30
        radius: 15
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
        width: root.width - 80
        from: root.from
        to: root.to
        value: root.value
        onMoved: root.userMoved(value)

        background: Rectangle {
            x: slider.leftPadding
            y: slider.topPadding + slider.availableHeight / 2 - height / 2
            implicitWidth: 160
            implicitHeight: 5
            width: slider.availableWidth
            height: implicitHeight
            radius: 3
            color: "#33FFFFFF"

            Rectangle {
                width: slider.visualPosition * parent.width
                height: parent.height
                radius: 3
                color: root.muted ? Theme.textMuted : Theme.primary
            }
        }

        handle: Rectangle {
            x: slider.leftPadding + slider.visualPosition * (slider.availableWidth - width)
            y: slider.topPadding + slider.availableHeight / 2 - height / 2
            implicitWidth: 14
            implicitHeight: 14
            radius: 7
            color: "#FFFFFF"
            border.width: 2
            border.color: root.muted ? Theme.textMuted : Theme.primary
            scale: slider.pressed ? 1.15 : 1.0

            Behavior on scale {
                NumberAnimation { duration: 100 }
            }
        }
    }

    Text {
        anchors.verticalCenter: parent.verticalCenter
        width: 36
        horizontalAlignment: Text.AlignRight
        text: Math.round(root.value) + root.suffix
        color: Theme.textSecondary
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontXs
    }
}
