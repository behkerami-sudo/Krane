import QtQuick
import KraneNext

// Windows 11-inspired flat Material geometric window title bar.
// Provides generous touch-friendly Minimize, Maximize/Restore, and Close controls,
// crisp geometric vector glyphs, rounded top corners, and restrained red close hover.
Item {
    id: root
    property string title: ""
    property string subtitle: ""
    property string iconName: ""
    property bool active: true
    property bool maximized: false
    property bool showMinimize: true
    property bool showMaximize: true
    property bool showClose: true
    property int barHeight: configService.windowTitleBarHeight
    property int buttonWidth: Math.max(configService.windowControlSize, 42)
    property int cornerRadius: configService.windowRoundedCorners && !maximized ? Theme.radiusXl : 0
    property bool closeRedHover: configService.windowCloseRedHover

    default property alias extraControls: extraRow.data

    signal minimizeClicked()
    signal maximizeClicked()
    signal closeClicked()
    signal dragRequested(real dx, real dy)

    width: parent ? parent.width : 640
    height: Math.max(40, barHeight)

    // Unified active/inactive titlebar surface matching Openbox KraneNext themes (Qt 6.5-safe top rounding)
    Rectangle {
        anchors.fill: parent
        color: root.active ? Theme.windowActiveBar : Theme.windowInactiveBar
        radius: root.cornerRadius

        // Square off bottom-left and bottom-right corners cleanly without clip layers
        Rectangle {
            visible: root.cornerRadius > 0
            anchors.bottom: parent.bottom
            anchors.left: parent.left
            anchors.right: parent.right
            height: Math.min(root.cornerRadius, parent.height / 2)
            color: parent.color
        }

        // Flat bottom hairline separator
        Rectangle {
            anchors.bottom: parent.bottom
            anchors.left: parent.left
            anchors.right: parent.right
            height: 1
            color: Theme.borderSubtle
        }
    }

    // Drag & double-tap maximize area behind buttons
    MouseArea {
        id: dragArea
        anchors.fill: parent
        anchors.rightMargin: controlsRow.width + extraRow.width + 12
        property real startX: 0
        property real startY: 0
        onPressed: (mouse) => {
            startX = mouse.x
            startY = mouse.y
        }
        onPositionChanged: (mouse) => {
            if (!pressed || root.maximized) return
            root.dragRequested(mouse.x - startX, mouse.y - startY)
        }
        onDoubleClicked: {
            if (root.showMaximize) root.maximizeClicked()
        }
    }

    // Left: App icon + readable title & optional subtitle
    Row {
        anchors.left: parent.left
        anchors.leftMargin: 16
        anchors.right: rightCluster.left
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        spacing: 10

        AppIcon {
            visible: root.iconName.length > 0
            iconName: root.iconName
            size: Theme.iconMd
            anchors.verticalCenter: parent.verticalCenter
            opacity: root.active ? 1.0 : 0.65
        }

        Column {
            anchors.verticalCenter: parent.verticalCenter
            width: Math.max(0, parent.width - (root.iconName.length > 0 ? 34 : 0))
            spacing: 0

            Text {
                width: parent.width
                text: root.title
                color: root.active ? Theme.textPrimary : Theme.textSecondary
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontMd
                font.weight: Font.DemiBold
                elide: Text.ElideRight
            }

            Text {
                visible: root.subtitle.length > 0 && root.height >= 44
                width: parent.width
                text: root.subtitle
                color: Theme.textMuted
                font.family: Theme.fontFamily
                font.pixelSize: Math.max(10, Theme.fontXs - 1)
                elide: Text.ElideRight
            }
        }
    }

    // Right: Optional extra controls + Windows 11-style Minimize / Maximize / Close
    Row {
        id: rightCluster
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        spacing: 0

        Row {
            id: extraRow
            anchors.verticalCenter: parent.verticalCenter
            rightPadding: 6
            spacing: 4
        }

        Row {
            id: controlsRow
            height: parent.height
            spacing: 0

            // Minimize button (clean horizontal bar)
            Rectangle {
                visible: root.showMinimize
                width: root.buttonWidth + 4
                height: parent.height
                color: minMouse.pressed
                    ? Theme.bgSurfacePressed
                    : (minMouse.containsMouse ? Theme.bgSurfaceHover : "transparent")

                Behavior on color { ColorAnimation { duration: Theme.animInstant } }

                Rectangle {
                    anchors.centerIn: parent
                    width: 12
                    height: 1.5
                    radius: 1
                    color: root.active ? Theme.textPrimary : Theme.textSecondary
                }

                MouseArea {
                    id: minMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.minimizeClicked()
                }
            }

            // Maximize / Restore button (crisp single or overlapping square outline)
            Rectangle {
                visible: root.showMaximize
                width: root.buttonWidth + 4
                height: parent.height
                color: maxMouse.pressed
                    ? Theme.bgSurfacePressed
                    : (maxMouse.containsMouse ? Theme.bgSurfaceHover : "transparent")

                Behavior on color { ColorAnimation { duration: Theme.animInstant } }

                Item {
                    anchors.centerIn: parent
                    width: 12
                    height: 12

                    // Back square when maximized (restore state)
                    Rectangle {
                        visible: root.maximized
                        x: 3; y: 0
                        width: 9; height: 9
                        radius: 1.5
                        color: "transparent"
                        border.width: 1.5
                        border.color: root.active ? Theme.textPrimary : Theme.textSecondary
                    }

                    // Primary square
                    Rectangle {
                        x: root.maximized ? 0 : 0.5
                        y: root.maximized ? 3 : 0.5
                        width: root.maximized ? 9 : 11
                        height: root.maximized ? 9 : 11
                        radius: 1.5
                        color: root.maximized
                            ? (maxMouse.containsMouse ? Theme.bgSurfaceHover : (root.active ? Theme.bgSurface : Theme.bgSidebar))
                            : "transparent"
                        border.width: 1.5
                        border.color: root.active ? Theme.textPrimary : Theme.textSecondary
                    }
                }

                MouseArea {
                    id: maxMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.maximizeClicked()
                }
            }

            // Close button (restrained Material red hover & pressed state, Qt 6.5-safe top-right rounding)
            Item {
                id: closeBtn
                visible: root.showClose
                width: root.buttonWidth + 6
                height: parent.height
                readonly property color bgColor: {
                    if (closeMouse.pressed) return root.closeRedHover ? "#B71C1C" : Theme.bgSurfacePressed
                    if (closeMouse.containsMouse) return root.closeRedHover ? "#D32F2F" : Theme.bgSurfaceHover
                    return "transparent"
                }

                Rectangle {
                    anchors.fill: parent
                    radius: root.cornerRadius
                    color: closeBtn.bgColor
                    Behavior on color { ColorAnimation { duration: Theme.animInstant } }
                }

                // Square off top-left, bottom-left, and bottom-right corners of close hover fill
                Rectangle {
                    visible: root.cornerRadius > 0 && closeBtn.bgColor.a > 0
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    anchors.left: parent.left
                    width: Math.min(root.cornerRadius, parent.width / 2)
                    color: closeBtn.bgColor
                }
                Rectangle {
                    visible: root.cornerRadius > 0 && closeBtn.bgColor.a > 0
                    anchors.bottom: parent.bottom
                    anchors.left: parent.left
                    anchors.right: parent.right
                    height: Math.min(root.cornerRadius, parent.height / 2)
                    color: closeBtn.bgColor
                }

                Item {
                    anchors.centerIn: parent
                    width: 12
                    height: 12

                    Rectangle {
                        anchors.centerIn: parent
                        width: 14
                        height: 1.5
                        radius: 1
                        rotation: 45
                        color: (closeMouse.containsMouse && root.closeRedHover) ? "#FFFFFF" : (root.active ? Theme.textPrimary : Theme.textSecondary)
                    }
                    Rectangle {
                        anchors.centerIn: parent
                        width: 14
                        height: 1.5
                        radius: 1
                        rotation: -45
                        color: (closeMouse.containsMouse && root.closeRedHover) ? "#FFFFFF" : (root.active ? Theme.textPrimary : Theme.textSecondary)
                    }
                }

                MouseArea {
                    id: closeMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.closeClicked()
                }
            }
        }
    }
}
