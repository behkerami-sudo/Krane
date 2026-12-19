import QtQuick
import QtQuick.Window
import KraneNext

Window {
    id: desktop
    property int bottomReserved: 48
    visible: true
    color: "#0F172A"
    flags: Qt.FramelessWindowHint | Qt.WindowStaysOnBottomHint
    title: "Krane Next Desktop"

    Component.onCompleted: {
        windowManager.configureDesktopWindow(desktop)
    }

    // Remix OS-inspired deep blue/slate fallback gradient when no wallpaper file is chosen
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0.0; color: "#0B1628" }
            GradientStop { position: 0.45; color: "#122B49" }
            GradientStop { position: 1.0; color: "#0D1B2A" }
        }

        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.verticalCenter: parent.verticalCenter
            anchors.verticalCenterOffset: -40
            width: Math.min(parent.width, parent.height) * 0.85
            height: width
            radius: width / 2
            color: "#142196F3"
        }
    }

    // User Wallpaper Image
    Image {
        anchors.fill: parent
        visible: configService.wallpaperPath.length > 0 && status === Image.Ready
        source: configService.wallpaperPath.length > 0
            ? (configService.wallpaperPath.startsWith("file://") ? configService.wallpaperPath : "file://" + configService.wallpaperPath)
            : ""
        asynchronous: true
        cache: false
        fillMode: {
            if (configService.wallpaperFit === "fit") return Image.PreserveAspectFit
            if (configService.wallpaperFit === "stretch") return Image.Stretch
            return Image.PreserveAspectCrop
        }
    }

    // Click empty desktop to close popups; right-click or touch long-press opens desktop menu
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        pressAndHoldInterval: 550
        onPressAndHold: (mouse) => {
            shellState.closeAllPopups()
            desktopMenu.x = Math.max(8, Math.min(mouse.x, desktop.width - desktopMenu.width - 12))
            desktopMenu.y = Math.max(8, Math.min(mouse.y, desktop.height - desktop.bottomReserved - desktopMenu.height - 12))
            desktopMenu.open = true
        }
        onClicked: (mouse) => {
            shellState.closeAllPopups()
            if (mouse.button === Qt.RightButton) {
                desktopMenu.x = Math.max(8, Math.min(mouse.x, desktop.width - desktopMenu.width - 12))
                desktopMenu.y = Math.max(8, Math.min(mouse.y, desktop.height - desktop.bottomReserved - desktopMenu.height - 12))
                desktopMenu.open = true
            } else {
                desktopMenu.open = false
            }
        }
    }

    // Edit Mode banner
    GlassCard {
        visible: configService.editWidgets
        anchors.top: parent.top
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.topMargin: 16
        width: editRow.implicitWidth + 24
        height: 44
        z: 50

        Row {
            id: editRow
            anchors.centerIn: parent
            spacing: 12

            Text {
                text: "Widget Layout Mode — Drag widgets to reposition"
                color: Theme.textPrimary
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSm
                anchors.verticalCenter: parent.verticalCenter
            }

            ActionButton {
                text: "Done"
                active: true
                implicitHeight: 30
                onClicked: configService.editWidgets = false
            }
        }
    }

    // Desktop Widgets Layer (clamped safely across portrait <-> landscape rotations)
    Item {
        id: widgetLayer
        visible: configService.showWidgets
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.bottomMargin: desktop.bottomReserved

        readonly property int snapGrid: 16

        ClockWidget {
            id: clockWidget
            widgetId: "clock"
            visible: configService.widgetConfig("clock").enabled !== false
            x: Math.max(0, Math.min(Math.max(0, widgetLayer.width - width), Math.round((configService.widgetConfig("clock").x || 0.035) * widgetLayer.width)))
            y: Math.max(0, Math.min(Math.max(0, widgetLayer.height - height), Math.round((configService.widgetConfig("clock").y || 0.055) * widgetLayer.height)))
            editMode: configService.editWidgets
            onMovedTo: (px, py) => {
                const sx = Math.round(px / widgetLayer.snapGrid) * widgetLayer.snapGrid
                const sy = Math.round(py / widgetLayer.snapGrid) * widgetLayer.snapGrid
                configService.setWidgetPosition("clock", sx / Math.max(1, widgetLayer.width), sy / Math.max(1, widgetLayer.height))
            }
        }

        SystemMonitorWidget {
            id: sysmonWidget
            widgetId: "sysmon"
            visible: configService.widgetConfig("sysmon").enabled !== false
            x: Math.max(0, Math.min(Math.max(0, widgetLayer.width - width), Math.round((configService.widgetConfig("sysmon").x || 0.035) * widgetLayer.width)))
            y: Math.max(0, Math.min(Math.max(0, widgetLayer.height - height), Math.round((configService.widgetConfig("sysmon").y || 0.25) * widgetLayer.height)))
            editMode: configService.editWidgets
            onMovedTo: (px, py) => {
                const sx = Math.round(px / widgetLayer.snapGrid) * widgetLayer.snapGrid
                const sy = Math.round(py / widgetLayer.snapGrid) * widgetLayer.snapGrid
                configService.setWidgetPosition("sysmon", sx / Math.max(1, widgetLayer.width), sy / Math.max(1, widgetLayer.height))
            }
        }

        MediaWidget {
            id: mediaWidget
            widgetId: "media"
            visible: configService.widgetConfig("media").enabled !== false
            x: Math.max(0, Math.min(Math.max(0, widgetLayer.width - width), Math.round((configService.widgetConfig("media").x || 0.035) * widgetLayer.width)))
            y: Math.max(0, Math.min(Math.max(0, widgetLayer.height - height), Math.round((configService.widgetConfig("media").y || 0.44) * widgetLayer.height)))
            editMode: configService.editWidgets
            onMovedTo: (px, py) => {
                const sx = Math.round(px / widgetLayer.snapGrid) * widgetLayer.snapGrid
                const sy = Math.round(py / widgetLayer.snapGrid) * widgetLayer.snapGrid
                configService.setWidgetPosition("media", sx / Math.max(1, widgetLayer.width), sy / Math.max(1, widgetLayer.height))
            }
        }
    }

    // Desktop Right-Click / Long-Press Menu
    ContextMenu {
        id: desktopMenu
        items: [
            { id: "next-wallpaper", label: "Next Wallpaper", icon: "preferences-desktop-wallpaper" },
            { id: "cycle-fit", label: "Fit Mode: " + configService.wallpaperFit, icon: "zoom-fit-best" },
            { separator: true },
            { id: "toggle-widgets", label: configService.showWidgets ? "Hide Widgets" : "Show Widgets", icon: "preferences-desktop" },
            { id: "edit-widgets", label: configService.editWidgets ? "Finish Editing Widgets" : "Edit Widget Layout", icon: "transform-move" },
            { id: "rotate-next", label: "Rotate Screen (" + displayService.rotation + ")", icon: "object-rotate-right", enabled: displayService.available },
            { id: "toggle-keyboard", label: "On-Screen Keyboard", icon: "input-keyboard", enabled: keyboardService.available },
            { separator: true },
            { id: "open-terminal", label: "Open Terminal", icon: "utilities-terminal" },
            { id: "open-files", label: "Open File Manager", icon: "system-file-manager" },
            { id: "open-settings", label: "LXQt Settings", icon: "preferences-system" },
        ]
        onItemTriggered: (actionId) => {
            if (actionId === "next-wallpaper") configService.nextWallpaper()
            else if (actionId === "cycle-fit") configService.cycleWallpaperFit()
            else if (actionId === "toggle-widgets") configService.showWidgets = !configService.showWidgets
            else if (actionId === "edit-widgets") {
                configService.showWidgets = true
                configService.editWidgets = !configService.editWidgets
            } else if (actionId === "rotate-next") displayService.rotateNext()
            else if (actionId === "toggle-keyboard") keyboardService.toggle()
            else if (actionId === "open-terminal") appIndex.launchCommand("qterminal")
            else if (actionId === "open-files") appIndex.launchCommand("pcmanfm-qt")
            else if (actionId === "open-settings") appIndex.launchCommand("lxqt-config")
        }
    }
}
