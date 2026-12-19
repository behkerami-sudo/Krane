import QtQuick
import QtQuick.Controls.Basic
import KraneNext

Row {
    id: root
    property string iconName: ""
    property real value: 0
    property real from: 0
    property real to: 100
    property real stepSize: 0
    property string suffix: "%"
    property bool muted: false
    property bool showReadout: true
    property int readoutWidth: 48
    signal userMoved(real newValue)
    signal iconClicked()

    readonly property bool hasIcon: iconName.length > 0

    height: Theme.touchTarget
    spacing: hasIcon || showReadout ? Theme.spaceSm : 0

    Rectangle {
        visible: root.hasIcon
        width: Theme.touchTarget
        height: Theme.touchTarget
        radius: width / 2
        anchors.verticalCenter: parent.verticalCenter
        color: iconMouse.containsMouse ? Theme.bgSurfaceHover : "transparent"

        AppIcon {
            anchors.centerIn: parent
            iconName: root.iconName
            size: Theme.iconMd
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
        width: Math.max(
            80,
            root.width
                - (root.hasIcon ? (Theme.touchTarget + root.spacing) : 0)
                - (root.showReadout ? (root.readoutWidth + root.spacing) : 0)
        )
        height: Theme.touchTarget
        from: root.from
        to: root.to
        stepSize: root.stepSize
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
            color: Theme.bgTrack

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
            implicitWidth: Theme.touchMode ? 24 : 16
            implicitHeight: Theme.touchMode ? 24 : 16
            radius: width / 2
            color: Theme.textOnPrimary
            border.width: 2
            border.color: root.muted ? Theme.textMuted : Theme.primary
            scale: slider.pressed ? 1.12 : 1.0

            Behavior on scale {
                NumberAnimation { duration: Theme.animFast }
            }
        }
    }

    Text {
        visible: root.showReadout
        anchors.verticalCenter: parent.verticalCenter
        width: root.readoutWidth
        horizontalAlignment: Text.AlignRight
        text: Math.round(slider.pressed ? slider.value : root.value) + root.suffix
        color: Theme.textSecondary
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSm
    }
}
