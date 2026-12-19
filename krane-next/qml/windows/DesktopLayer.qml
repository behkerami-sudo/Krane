import QtQuick
import QtQuick.Window
import KraneNext

Window {
    id: desktop
    property int bottomReserved: 64
    visible: true
    color: Theme.bgDesktopBottom
    flags: Qt.FramelessWindowHint | Qt.WindowStaysOnBottomHint
    title: "Krane Next Desktop"

    Component.onCompleted: {
        windowManager.configureDesktopWindow(desktop)
    }

    // Calm, restrained gradient adapting cleanly to Dark and Light themes (no decorative glows)
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0.0; color: Theme.bgDesktopTop }
            GradientStop { position: 0.52; color: Theme.bgDesktopMid }
            GradientStop { position: 1.0; color: Theme.bgDesktopBottom }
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

    // Edit Mode banner with one-tap Reset Layout
    GlassCard {
        visible: configService.editWidgets
        anchors.top: parent.top
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.topMargin: 16
        width: Math.min(parent.width - 32, editRow.implicitWidth + 30)
        height: Theme.touchMode ? 54 : 46
        radius: height / 2
        z: 50

        Row {
            id: editRow
            anchors.centerIn: parent
            spacing: 12

            Text {
                text: "Widget Layout Mode — Drag widgets to align"
                color: Theme.textPrimary
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSm
                font.weight: Font.Medium
                anchors.verticalCenter: parent.verticalCenter
            }

            ActionButton {
                text: "Reset Grid"
                implicitHeight: 34
                horizontalPadding: 12
                onClicked: configService.resetWidgetLayout()
            }

            ActionButton {
                text: "Done"
                active: true
                implicitHeight: 34
                horizontalPadding: 14
                onClicked: configService.editWidgets = false
            }
        }
    }

    // Desktop Widgets Layer — snapped to a clean 16px modular grid across rotations
    Item {
        id: widgetLayer
        visible: configService.showWidgets
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.bottomMargin: desktop.bottomReserved

        readonly property int snapGrid: Theme.widgetGap

        function widgetCoord(widgetId, key, fallback) {
            const cfg = configService.widgetConfig(widgetId)
            const val = cfg ? cfg[key] : undefined
            return (val !== undefined && val !== null && !isNaN(val)) ? val : fallback
        }
        function clampX(normX, w) {
            const raw = Math.round(normX * widgetLayer.width)
            return Math.max(Theme.widgetMargin, Math.min(Math.max(Theme.widgetMargin, widgetLayer.width - w - Theme.widgetMargin), raw))
        }
        function clampY(normY, h) {
            const raw = Math.round(normY * widgetLayer.height)
            return Math.max(Theme.widgetMargin, Math.min(Math.max(Theme.widgetMargin, widgetLayer.height - h - Theme.widgetMargin), raw))
        }
        function saveSnapped(widgetId, px, py) {
            const sx = Math.round((px - Theme.widgetMargin) / widgetLayer.snapGrid) * widgetLayer.snapGrid + Theme.widgetMargin
            const sy = Math.round((py - Theme.widgetMargin) / widgetLayer.snapGrid) * widgetLayer.snapGrid + Theme.widgetMargin
            configService.setWidgetPosition(widgetId, sx / Math.max(1, widgetLayer.width), sy / Math.max(1, widgetLayer.height))
        }

        ClockWidget {
            id: clockWidget
            visible: configService.widgetConfig("clock").enabled !== false
            x: widgetLayer.clampX(widgetLayer.widgetCoord("clock", "x", 0.016), width)
            y: widgetLayer.clampY(widgetLayer.widgetCoord("clock", "y", 0.024), height)
            editMode: configService.editWidgets
            onMovedTo: (px, py) => widgetLayer.saveSnapped("clock", px, py)
        }

        WeatherWidget {
            id: weatherWidget
            visible: configService.widgetConfig("weather").enabled !== false
            width: Math.max(Theme.widgetMinWidth, Math.min(Theme.widgetMaxWidth, configService.widgetConfig("weather").w || Theme.widgetWidth))
            height: Math.max(Theme.widgetMinHeight, Math.min(Theme.widgetMaxHeight, configService.widgetConfig("weather").h || Theme.widgetHeight))
            x: widgetLayer.clampX(widgetLayer.widgetCoord("weather", "x", 0.172), width)
            y: widgetLayer.clampY(widgetLayer.widgetCoord("weather", "y", 0.024), height)
            editMode: configService.editWidgets
            onMovedTo: (px, py) => widgetLayer.saveSnapped("weather", px, py)
            onResizedTo: (w, h) => configService.setWidgetSize("weather", w, h)
        }

        CalendarWidget {
            id: calendarWidget
            visible: configService.widgetConfig("calendar").enabled !== false
            x: widgetLayer.clampX(widgetLayer.widgetCoord("calendar", "x", 0.016), width)
            y: widgetLayer.clampY(widgetLayer.widgetCoord("calendar", "y", 0.172), height)
            editMode: configService.editWidgets
            onMovedTo: (px, py) => widgetLayer.saveSnapped("calendar", px, py)
        }

        SystemMonitorWidget {
            id: sysmonWidget
            visible: configService.widgetConfig("sysmon").enabled !== false
            x: widgetLayer.clampX(widgetLayer.widgetCoord("sysmon", "x", 0.172), width)
            y: widgetLayer.clampY(widgetLayer.widgetCoord("sysmon", "y", 0.172), height)
            editMode: configService.editWidgets
            onMovedTo: (px, py) => widgetLayer.saveSnapped("sysmon", px, py)
        }

        MediaWidget {
            id: mediaWidget
            visible: configService.widgetConfig("media").enabled !== false
            x: widgetLayer.clampX(widgetLayer.widgetCoord("media", "x", 0.016), width)
            y: widgetLayer.clampY(widgetLayer.widgetCoord("media", "y", 0.320), height)
            editMode: configService.editWidgets
            onMovedTo: (px, py) => widgetLayer.saveSnapped("media", px, py)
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
            { id: "reset-widgets", label: "Reset Widget Grid", icon: "view-refresh" },
            { id: "rotate-next", label: "Rotate Screen (" + displayService.rotation + ")", icon: "object-rotate-right", enabled: displayService.available },
            { id: "toggle-keyboard", label: "On-Screen Keyboard", icon: "input-keyboard", enabled: keyboardService.available },
            { separator: true },
            { id: "open-terminal", label: "Open Terminal", icon: "utilities-terminal" },
            { id: "open-files", label: "Open File Manager", icon: "system-file-manager" },
            { id: "open-krane-settings", label: "Krane Settings", icon: "preferences-desktop-theme" },
            { id: "open-settings", label: "LXQt Settings", icon: "preferences-system" },
        ]
        onItemTriggered: (actionId) => {
            if (actionId === "next-wallpaper") configService.nextWallpaper()
            else if (actionId === "cycle-fit") configService.cycleWallpaperFit()
            else if (actionId === "toggle-widgets") configService.showWidgets = !configService.showWidgets
            else if (actionId === "edit-widgets") {
                configService.showWidgets = true
                configService.editWidgets = !configService.editWidgets
            } else if (actionId === "reset-widgets") configService.resetWidgetLayout()
            else if (actionId === "rotate-next") displayService.rotateNext()
            else if (actionId === "toggle-keyboard") keyboardService.toggle()
            else if (actionId === "open-terminal") appIndex.launchCommand("qterminal")
            else if (actionId === "open-files") appIndex.launchCommand("pcmanfm-qt")
            else if (actionId === "open-krane-settings") shellState.openSettings("appearance")
            else if (actionId === "open-settings") appIndex.launchCommand("lxqt-config")
        }
    }
}
