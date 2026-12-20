import QtQuick
import QtQuick.Window
import KraneNext

Window {
    id: desktop
    property int topReserved: 0
    property int bottomReserved: 64
    signal desktopInteracted()

    visible: true
    color: Theme.bgDesktopBottom
    flags: Qt.FramelessWindowHint | Qt.WindowStaysOnBottomHint
    title: "Krane Next Desktop"

    function assertDesktopLayer() {
        windowManager.configureDesktopWindow(desktop)
        if (desktop.visible) {
            windowManager.lowerWindow(desktop)
        }
    }

    Component.onCompleted: {
        desktop.assertDesktopLayer()
        desktopBootTimer1.start()
        desktopBootTimer2.start()
        desktopBootTimer3.start()
    }

    onVisibleChanged: {
        if (desktop.visible) {
            desktop.assertDesktopLayer()
        }
    }

    // Re-assert BELOW stacking after Openbox/picom finish initial mapping
    Timer { id: desktopBootTimer1; interval: 250; repeat: false; onTriggered: desktop.assertDesktopLayer() }
    Timer { id: desktopBootTimer2; interval: 900; repeat: false; onTriggered: desktop.assertDesktopLayer() }
    Timer { id: desktopBootTimer3; interval: 1800; repeat: false; onTriggered: desktop.assertDesktopLayer() }

    // Calm flat neutral desktop canvas (no heavy gradients or glow effects)
    Rectangle {
        anchors.fill: parent
        color: Theme.bgDesktopTop
    }

    // User Wallpaper Image (cached & scaled to display dimensions to protect 4 GB RAM)
    Image {
        anchors.fill: parent
        visible: configService.wallpaperPath.length > 0 && status === Image.Ready
        source: configService.wallpaperPath.length > 0
            ? (configService.wallpaperPath.startsWith("file://") ? configService.wallpaperPath : "file://" + configService.wallpaperPath)
            : ""
        sourceSize: Qt.size(Math.max(1, desktop.width), Math.max(1, desktop.height))
        asynchronous: true
        cache: true
        fillMode: {
            if (configService.wallpaperFit === "fit") return Image.PreserveAspectFit
            if (configService.wallpaperFit === "stretch") return Image.Stretch
            return Image.PreserveAspectCrop
        }
    }

    // Click empty desktop to close popups and reinforce dock/desktop X11 stacking order
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        pressAndHoldInterval: 550
        onPressAndHold: (mouse) => {
            shellState.closeAllPopups()
            desktop.desktopInteracted()
            desktopMenu.x = Math.max(8, Math.min(mouse.x, desktop.width - desktopMenu.width - 12))
            desktopMenu.y = Math.max(desktop.topReserved + 8, Math.min(mouse.y, desktop.height - desktop.bottomReserved - desktopMenu.height - 12))
            desktopMenu.open = true
        }
        onClicked: (mouse) => {
            shellState.closeAllPopups()
            desktop.desktopInteracted()
            if (mouse.button === Qt.RightButton) {
                desktopMenu.x = Math.max(8, Math.min(mouse.x, desktop.width - desktopMenu.width - 12))
                desktopMenu.y = Math.max(desktop.topReserved + 8, Math.min(mouse.y, desktop.height - desktopMenu.bottomReserved - desktopMenu.height - 12))
                desktopMenu.open = true
            } else {
                desktopMenu.open = false
            }
        }
    }

    // Edit Mode banner with one-tap Manage Widgets & Reset Grid
    GlassCard {
        visible: configService.editWidgets
        anchors.top: parent.top
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.topMargin: desktop.topReserved + 16
        width: Math.min(parent.width - 32, editRow.implicitWidth + 32)
        height: Theme.touchMode ? 54 : 46
        radius: Theme.radiusLg
        z: 50

        Row {
            id: editRow
            anchors.centerIn: parent
            spacing: 10

            Text {
                text: "Widget Layout Mode — Drag or resize tiles"
                color: Theme.textPrimary
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSm
                font.weight: Font.Medium
                anchors.verticalCenter: parent.verticalCenter
            }

            ActionButton {
                text: "Manage"
                implicitHeight: 34
                horizontalPadding: 12
                onClicked: shellState.openSettings("widgets")
            }

            ActionButton {
                text: "Reference Grid"
                implicitHeight: 34
                horizontalPadding: 12
                onClicked: configService.applyReferenceShowcaseLayout()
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

    // Dynamic Modular Desktop Widgets Layer (single reactive source of truth: configService.widgetList)
    Item {
        id: widgetLayer
        visible: configService.showWidgets
        anchors.top: parent.top
        anchors.topMargin: desktop.topReserved
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.bottomMargin: desktop.bottomReserved

        readonly property int snapGrid: Theme.widgetGap

        function clampX(normX, w) {
            const safeNorm = (normX !== undefined && normX !== null && !isNaN(normX)) ? normX : 0.0125
            const raw = Math.round(safeNorm * widgetLayer.width)
            return Math.max(Theme.widgetMargin, Math.min(Math.max(Theme.widgetMargin, widgetLayer.width - w - Theme.widgetMargin), raw))
        }
        function clampY(normY, h) {
            const safeNorm = (normY !== undefined && normY !== null && !isNaN(normY)) ? normY : 0.021
            const raw = Math.round(safeNorm * widgetLayer.height)
            return Math.max(Theme.widgetMargin, Math.min(Math.max(Theme.widgetMargin, widgetLayer.height - h - Theme.widgetMargin), raw))
        }
        function saveSnapped(widgetId, px, py) {
            const sx = Math.round((px - Theme.widgetMargin) / widgetLayer.snapGrid) * widgetLayer.snapGrid + Theme.widgetMargin
            const sy = Math.round((py - Theme.widgetMargin) / widgetLayer.snapGrid) * widgetLayer.snapGrid + Theme.widgetMargin
            configService.setWidgetPosition(widgetId, sx / Math.max(1, widgetLayer.width), sy / Math.max(1, widgetLayer.height))
        }

        function componentForType(type) {
            if (type === "clock") return clockComp
            if (type === "weather") return weatherComp
            if (type === "calendar") return calendarComp
            if (type === "sysmon") return sysmonComp
            if (type === "battery") return batteryComp
            if (type === "quick") return quickComp
            if (type === "media") return mediaComp
            if (type === "weather_hilo") return weatherHiLoComp
            if (type === "weather_forecast_wide") return weatherForecastWideComp
            if (type === "weather_dot_cloud") return weatherDotCloudComp
            if (type === "weather_mini_cluster") return weatherMiniClusterComp
            if (type === "analog_clock_light") return analogClockLightComp
            if (type === "analog_clock_dark") return analogClockDarkComp
            if (type === "vertical_dot_clock") return verticalDotClockComp
            if (type === "day_timezone") return dayTimezoneComp
            if (type === "date_serif") return dateSerifComp
            if (type === "coordinates") return coordinatesComp
            if (type === "steps_streak") return stepsStreakComp
            if (type === "screentime_dots") return screentimeDotsComp
            if (type === "screentime_overlimit") return screentimeOverlimitComp
            if (type === "app_limit_counter") return appLimitCounterComp
            if (type === "weekly_screentime") return weeklyScreentimeComp
            if (type === "activity_dot_grid") return activityDotGridComp
            if (type === "music_dot") return musicDotComp
            if (type === "album_art") return albumArtComp
            if (type === "pair_device") return pairDeviceComp
            if (type === "earbuds_connect") return earbudsConnectComp
            if (type === "flight_card") return flightCardComp
            if (type === "voice_recorder") return voiceRecorderComp
            if (type === "timer_circle") return timerCircleComp
            if (type === "auto_rotate_circle") return autoRotateCircleComp
            if (type === "compass") return compassComp
            if (type === "screen_recorder") return screenRecorderComp
            if (type === "location_access") return locationAccessComp
            if (type === "mic_access") return micAccessComp
            if (type === "aeroplane_circle") return aeroplaneCircleComp
            if (type === "power_profile") return powerProfileComp
            if (type === "dot_mascot") return dotMascotComp
            if (type === "dot_burst") return dotBurstComp
            if (type === "dot_ring") return dotRingComp
            if (type === "photo_frame") return photoFrameComp
            if (type === "quick_cluster") return quickClusterComp
            return null
        }

        Component { id: clockComp; ClockWidget {} }
        Component { id: weatherComp; WeatherWidget {} }
        Component { id: calendarComp; CalendarWidget {} }
        Component { id: sysmonComp; SystemMonitorWidget {} }
        Component { id: batteryComp; BatteryWidget {} }
        Component { id: quickComp; QuickSettingsWidget {} }
        Component { id: mediaComp; MediaWidget {} }
        Component { id: weatherHiLoComp; WeatherHiLoCircleWidget {} }
        Component { id: weatherForecastWideComp; WeatherForecastWideWidget {} }
        Component { id: weatherDotCloudComp; WeatherDotCloudWidget {} }
        Component { id: weatherMiniClusterComp; WeatherMiniClusterWidget {} }
        Component { id: analogClockLightComp; AnalogClockLightWidget {} }
        Component { id: analogClockDarkComp; AnalogClockDarkWidget {} }
        Component { id: verticalDotClockComp; VerticalDotClockWidget {} }
        Component { id: dayTimezoneComp; DayTimezoneWidget {} }
        Component { id: dateSerifComp; DateSerifWidget {} }
        Component { id: coordinatesComp; CoordinatesWidget {} }
        Component { id: stepsStreakComp; StepsStreakWidget {} }
        Component { id: screentimeDotsComp; ScreenTimeDotsWidget {} }
        Component { id: screentimeOverlimitComp; ScreenTimeOverLimitWidget {} }
        Component { id: appLimitCounterComp; AppLimitCounterWidget {} }
        Component { id: weeklyScreentimeComp; WeeklyScreenTimeWidget {} }
        Component { id: activityDotGridComp; ActivityDotGridWidget {} }
        Component { id: musicDotComp; MusicDotWidget {} }
        Component { id: albumArtComp; AlbumArtWidget {} }
        Component { id: pairDeviceComp; PairDeviceWidget {} }
        Component { id: earbudsConnectComp; EarbudsConnectWidget {} }
        Component { id: flightCardComp; FlightCardWidget {} }
        Component { id: voiceRecorderComp; VoiceRecorderWidget {} }
        Component { id: timerCircleComp; TimerCircleWidget {} }
        Component { id: autoRotateCircleComp; AutoRotateCircleWidget {} }
        Component { id: compassComp; CompassWidget {} }
        Component { id: screenRecorderComp; ScreenRecorderWidget {} }
        Component { id: locationAccessComp; LocationAccessWidget {} }
        Component { id: micAccessComp; MicAccessWidget {} }
        Component { id: aeroplaneCircleComp; AeroplaneCircleWidget {} }
        Component { id: powerProfileComp; PowerProfileWidget {} }
        Component { id: dotMascotComp; DotMascotWidget {} }
        Component { id: dotBurstComp; DotBurstWidget {} }
        Component { id: dotRingComp; DotRingWidget {} }
        Component { id: photoFrameComp; PhotoFrameWidget {} }
        Component { id: quickClusterComp; QuickPillClusterWidget {} }

        Repeater {
            id: widgetRepeater
            // Bound to reactive Q_PROPERTY NOTIFY widgetListChanged (fixes live add/remove bug!)
            model: configService.widgetList

            delegate: Loader {
                id: widgetLoader
                required property var modelData
                readonly property string instId: modelData.id || ""
                readonly property string instType: modelData.type || "clock"
                readonly property string instSize: modelData.size || "medium"
                readonly property bool instEnabled: modelData.enabled !== false

                property real liveNormX: (modelData.x !== undefined && modelData.x !== null) ? modelData.x : 0.0125
                property real liveNormY: (modelData.y !== undefined && modelData.y !== null) ? modelData.y : 0.021

                visible: instEnabled && sourceComponent !== null
                sourceComponent: instEnabled ? widgetLayer.componentForType(instType) : null

                x: widgetLayer.clampX(liveNormX, item ? item.width : Theme.widgetWidthForSize(instSize))
                y: widgetLayer.clampY(liveNormY, item ? item.height : Theme.widgetHeightForSize(instSize))
                z: (modelData.order || 0)

                onLoaded: {
                    if (!item) return
                    item.widgetId = instId
                    item.sizePreset = instSize
                    item.editMode = configService.editWidgets
                    if (instType === "clock" && modelData.use24h !== undefined) {
                        item.has24Override = true
                        item.use24Override = !!modelData.use24h
                    }
                    if (instType === "quick_cluster" && modelData.preset !== undefined) {
                        item.preset = String(modelData.preset)
                    }
                    if (instType === "photo_frame") {
                        if (modelData.variant !== undefined) item.variant = Number(modelData.variant)
                        if (modelData.imagePath !== undefined) item.imagePath = String(modelData.imagePath)
                    }
                    if (instType === "location_access" && modelData.blocked !== undefined) {
                        item.blocked = !!modelData.blocked
                    }
                    if (modelData.w && modelData.h) {
                        item.width = Math.max(Theme.widgetMinWidth, Math.min(Theme.widgetMaxWidth, modelData.w))
                        item.height = Math.max(Theme.widgetMinHeight, Math.min(Theme.widgetMaxHeight, modelData.h))
                    }
                }

                // Update geometry in-place without tearing down & reloading the widget QML tree
                Connections {
                    target: configService
                    function onEditWidgetsChanged() {
                        if (widgetLoader.item) {
                            widgetLoader.item.editMode = configService.editWidgets
                        }
                    }
                    function onWidgetGeometryChanged(widgetId, nx, ny, nw, nh) {
                        if (widgetId !== widgetLoader.instId) return
                        widgetLoader.liveNormX = nx
                        widgetLoader.liveNormY = ny
                        if (widgetLoader.item && nw > 0 && nh > 0) {
                            widgetLoader.item.width = Math.max(Theme.widgetMinWidth, Math.min(Theme.widgetMaxWidth, nw))
                            widgetLoader.item.height = Math.max(Theme.widgetMinHeight, Math.min(Theme.widgetMaxHeight, nh))
                        }
                    }
                }

                Connections {
                    target: widgetLoader.item
                    function onMovedTo(px, py) {
                        widgetLayer.saveSnapped(widgetLoader.instId, px, py)
                    }
                    function onResizedTo(w, h) {
                        configService.setWidgetSize(widgetLoader.instId, w, h)
                    }
                }
            }
        }
    }

    // Desktop Right-Click / Long-Press Menu
    ContextMenu {
        id: desktopMenu
        items: [
            { id: "manage-widgets", label: "Manage & Add Widgets", icon: "list-add" },
            { id: "load-ref-grid", label: "Load All Reference Widgets", icon: "view-grid" },
            { id: "edit-widgets", label: configService.editWidgets ? "Finish Editing Widgets" : "Edit Widget Layout", icon: "transform-move" },
            { id: "toggle-widgets", label: configService.showWidgets ? "Hide Widgets" : "Show Widgets", icon: "preferences-desktop" },
            { id: "reset-widgets", label: "Reset Widget Grid", icon: "view-refresh" },
            { separator: true },
            { id: "next-wallpaper", label: "Next Wallpaper", icon: "preferences-desktop-wallpaper" },
            { id: "cycle-fit", label: "Fit Mode: " + configService.wallpaperFit, icon: "zoom-fit-best" },
            { id: "rotate-next", label: "Rotate Screen (" + displayService.rotation + ")", icon: "object-rotate-right", enabled: displayService.available },
            { id: "toggle-keyboard", label: "On-Screen Keyboard", icon: "input-keyboard", enabled: keyboardService.available },
            { separator: true },
            { id: "open-terminal", label: "Open Terminal", icon: "utilities-terminal" },
            { id: "open-krane-files", label: "Open Files (Krane)", icon: "system-file-manager" },
            { id: "open-files", label: "Open PCManFM-Qt", icon: "folder" },
            { id: "open-krane-settings", label: "Krane Settings", icon: "preferences-desktop-theme" },
            { id: "open-settings", label: "LXQt Settings", icon: "preferences-system" },
        ]
        onItemTriggered: (actionId) => {
            if (actionId === "manage-widgets") shellState.openSettings("widgets")
            else if (actionId === "load-ref-grid") configService.applyReferenceShowcaseLayout()
            else if (actionId === "next-wallpaper") configService.nextWallpaper()
            else if (actionId === "cycle-fit") configService.cycleWallpaperFit()
            else if (actionId === "toggle-widgets") configService.showWidgets = !configService.showWidgets
            else if (actionId === "edit-widgets") {
                configService.showWidgets = true
                configService.editWidgets = !configService.editWidgets
            } else if (actionId === "reset-widgets") configService.resetWidgetLayout()
            else if (actionId === "rotate-next") displayService.rotateNext()
            else if (actionId === "toggle-keyboard") keyboardService.toggle()
            else if (actionId === "open-terminal") appIndex.launchCommand("qterminal")
            else if (actionId === "open-krane-files") shellState.togglePopup("files")
            else if (actionId === "open-files") appIndex.launchCommand("pcmanfm-qt")
            else if (actionId === "open-krane-settings") shellState.openSettings("appearance")
            else if (actionId === "open-settings") appIndex.launchCommand("lxqt-config")
        }
    }
}
