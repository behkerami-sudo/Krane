import QtQuick
import QtQuick.Window
import KraneNext

QtObject {
    id: shell

    readonly property var targetScreen: Qt.application.screens.length > 0 ? Qt.application.screens[0] : null
    readonly property int screenX: targetScreen ? targetScreen.virtualX : 0
    readonly property int screenY: targetScreen ? targetScreen.virtualY : 0
    readonly property int screenW: targetScreen ? targetScreen.width : 1200
    readonly property int screenH: targetScreen ? targetScreen.height : 1920

    // Bottom panel dimensions & visibility math
    readonly property int panelH: configService.panelHeight
    readonly property int panelBottomGap: configService.panelFloating ? configService.panelBottomMargin : 0
    readonly property int panelSideMargin: (configService.panelFloating || configService.panelWidthPercent < 100) ? configService.panelHorizontalMargin : 0
    readonly property int targetPanelW: {
        const pctW = Math.round(shell.screenW * (configService.panelWidthPercent / 100.0))
        const maxW = Math.max(240, shell.screenW - panelSideMargin * 2)
        return Math.max(Math.min(280, maxW), Math.min(maxW, pctW))
    }

    // Track whether the hidden dock is temporarily revealed by edge hover/swipe
    property bool dockEdgeRevealed: false

    // Strict visibility rules:
    //   always:      always shown
    //   auto:        hidden until edge reveal or active popup
    //   intelligent: hidden when no real app windows are open; shown when >= 1 open app window
    //   never:       always hidden
    readonly property bool dockShouldShow: {
        const mode = configService.panelVisibility
        if (mode === "never") return false
        if (mode === "auto") return dockEdgeRevealed || shellState.anyPopupOpen
        if (mode === "intelligent") return (windowManager.openAppWindowCount > 0) || dockEdgeRevealed || shellState.anyPopupOpen
        return true
    }

    // Reserve EWMH workspace strut only when dock is docked persistently or intelligent-active with open windows
    readonly property int reservedBottom: {
        const mode = configService.panelVisibility
        if (mode === "never" || mode === "auto") return 0
        if (mode === "intelligent") {
            return windowManager.openAppWindowCount > 0 ? (panelH + panelBottomGap) : 0
        }
        return panelH + panelBottomGap
    }

    readonly property int popupBottomOffset: dockShouldShow ? (panelH + panelBottomGap + 8) : 12

    // Keep global Theme synchronized dynamically with persistent ConfigService
    property Binding colorModeBinding: Binding { target: Theme; property: "colorMode"; value: configService.colorMode }
    property Binding accentBinding: Binding { target: Theme; property: "primary"; value: configService.accentColor }
    property Binding touchBinding: Binding { target: Theme; property: "touchMode"; value: configService.touchMode }
    property Binding fontFamBinding: Binding { target: Theme; property: "fontFamily"; value: configService.fontFamily }
    property Binding fontSizeBinding: Binding { target: Theme; property: "fontBaseSize"; value: configService.fontSize }
    property Binding fontScaleBinding: Binding { target: Theme; property: "fontScale"; value: configService.fontScale }
    property Binding animBinding: Binding { target: Theme; property: "animationsEnabled"; value: configService.animationsEnabled }
    property Binding reduceMotionBinding: Binding { target: Theme; property: "reduceMotion"; value: configService.reduceMotion }
    property Binding animIntensityBinding: Binding { target: Theme; property: "animationIntensity"; value: configService.animationIntensity }
    property Binding animSpeedBinding: Binding { target: Theme; property: "animationSpeed"; value: configService.animationSpeed }

    property DesktopLayer desktopLayer: DesktopLayer {
        x: shell.screenX
        y: shell.screenY
        width: shell.screenW
        height: shell.screenH
        bottomReserved: shell.reservedBottom
    }

    // Lightweight 6px edge reveal strip active only when auto/intelligent hide conceals the dock
    property Window dockEdgeTrigger: Window {
        id: edgeTriggerWin
        x: shell.screenX
        y: shell.screenY + shell.screenH - 6
        width: shell.screenW
        height: 6
        visible: (configService.panelVisibility === "auto" || configService.panelVisibility === "intelligent") && !shell.dockShouldShow
        color: "transparent"
        flags: Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint | Qt.ToolTip | Qt.WindowDoesNotAcceptFocus
        title: "Krane Dock Edge"

        onVisibleChanged: {
            if (visible) {
                windowManager.configureOverlayWindow(edgeTriggerWin, true, true, "dock")
            }
        }

        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            onEntered: shell.dockEdgeRevealed = true
            onClicked: shell.dockEdgeRevealed = true
        }

        DragHandler {
            target: null
            xAxis.enabled: false
            yAxis.enabled: true
            onActiveChanged: {
                if (!active && translation.y < -12) {
                    shell.dockEdgeRevealed = true
                }
            }
        }
    }

    property BottomPanel bottomPanel: BottomPanel {
        x: shell.screenX + Math.round((shell.screenW - shell.targetPanelW) / 2)
        y: shell.screenY + shell.screenH - shell.panelH - shell.panelBottomGap
        width: shell.targetPanelW
        height: shell.panelH
        strutHeight: shell.reservedBottom
        dockShown: shell.dockShouldShow
        onPointerLeftDock: {
            if (shell.dockEdgeRevealed) {
                shell.dockEdgeRevealed = false
            }
        }
    }

    readonly property bool isLandscape: shell.screenW >= shell.screenH

    property StartDrawer startDrawer: StartDrawer {
        width: Math.max(360, shell.screenW - (shell.isLandscape ? 64 : 28))
        height: Math.max(420, shell.screenH - shell.popupBottomOffset - (shell.isLandscape ? 32 : 24))
        x: shell.screenX + Math.round((shell.screenW - width) / 2)
        y: shell.screenY + shell.screenH - shell.popupBottomOffset - height
    }

    property CommandPalette commandPalette: CommandPalette {
        width: Math.min(600, shell.screenW - 32)
        x: shell.screenX + Math.round((shell.screenW - width) / 2)
        y: shell.screenY + Math.round((shell.screenH - shell.reservedBottom - height) * 0.22)
    }

    property ControlCenter controlCenter: ControlCenter {
        width: Math.min(420, shell.screenW - 24)
        maxAllowedHeight: shell.screenH - shell.popupBottomOffset - 24
        x: shell.screenX + Math.min(shell.screenW - width - 12, (shell.bottomPanel.x - shell.screenX) + shell.bottomPanel.width - width)
        y: shell.screenY + shell.screenH - shell.popupBottomOffset - height
    }

    property NotificationSidebar notificationSidebar: NotificationSidebar {
        width: Math.min(420, shell.screenW)
        x: shell.screenX + shell.screenW - width
        y: shell.screenY
        height: shell.screenH - shell.reservedBottom
    }

    property SettingsWindow settingsWindow: SettingsWindow {
        width: Math.min(shell.isLandscape ? 920 : 760, shell.screenW - 32)
        height: Math.min(shell.isLandscape ? 690 : 820, shell.screenH - shell.reservedBottom - 36)
        x: shell.screenX + Math.round((shell.screenW - width) / 2)
        y: shell.screenY + Math.max(16, Math.round((shell.screenH - shell.reservedBottom - height) / 2))
    }

    property ToastOverlay toastOverlay: ToastOverlay {
        width: Math.min(384, shell.screenW - 28)
        x: shell.screenX + shell.screenW - width - 16
        y: shell.screenY + shell.screenH - shell.popupBottomOffset - height - 6
    }

    property OsdPopup osdPopup: OsdPopup {
        x: shell.screenX + Math.round((shell.screenW - width) / 2)
        y: shell.screenY + shell.screenH - shell.popupBottomOffset - height - 48
    }
}
