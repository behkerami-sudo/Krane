import QtQuick
import QtQuick.Window
import KraneNext

QtObject {
    id: shell

    readonly property var targetScreen: Qt.application.screens.length > 0 ? Qt.application.screens[0] : null
    readonly property int screenX: targetScreen ? targetScreen.virtualX : 0
    readonly property int screenY: targetScreen ? targetScreen.virtualY : 0
    readonly property int screenW: targetScreen ? targetScreen.width : 1920
    readonly property int screenH: targetScreen ? targetScreen.height : 1200

    // Panel / taskbar dimensions, position & visibility math
    readonly property string panelPos: configService.panelPosition === "top" ? "top" : "bottom"
    readonly property bool isTopPanel: panelPos === "top"
    readonly property int panelH: configService.panelHeight
    readonly property int panelEdgeGap: configService.panelFloating ? configService.panelBottomMargin : 0
    readonly property int panelSideMargin: (configService.panelFloating || configService.panelWidthPercent < 100) ? configService.panelHorizontalMargin : 0
    readonly property int targetPanelW: {
        const pctW = Math.round(shell.screenW * (configService.panelWidthPercent / 100.0))
        const maxW = Math.max(240, shell.screenW - panelSideMargin * 2)
        return Math.max(Math.min(280, maxW), Math.min(maxW, pctW))
    }

    // Track whether an auto/intelligent-hidden dock is temporarily revealed by edge hover/swipe
    property bool dockEdgeRevealed: false

    // Strict visibility rules:
    //   always:      always shown (guaranteed visible after boot)
    //   auto:        hidden until edge hover/swipe or active shell popup
    //   intelligent: hidden when no real app windows are open; shown when >= 1 open app window
    //   never:       always hidden
    readonly property bool dockShouldShow: {
        const mode = configService.panelVisibility
        if (mode === "never") return false
        if (mode === "auto") return dockEdgeRevealed || shellState.anyPopupOpen
        if (mode === "intelligent") return (windowManager.openAppWindowCount > 0) || dockEdgeRevealed || shellState.anyPopupOpen
        return true
    }

    // Reserve EWMH workspace strut only when dock is persistent or intelligent-active with open windows
    readonly property int reservedEdge: {
        const mode = configService.panelVisibility
        if (mode === "never" || mode === "auto") return 0
        if (mode === "intelligent") {
            return windowManager.openAppWindowCount > 0 ? (panelH + panelEdgeGap) : 0
        }
        return panelH + panelEdgeGap
    }
    readonly property int reservedTop: isTopPanel ? reservedEdge : 0
    readonly property int reservedBottom: isTopPanel ? 0 : reservedEdge

    readonly property int popupTopOffset: (isTopPanel && dockShouldShow) ? (panelH + panelEdgeGap + 8) : 12
    readonly property int popupBottomOffset: (!isTopPanel && dockShouldShow) ? (panelH + panelEdgeGap + 8) : 12

    // Keep global Theme synchronized dynamically with persistent ConfigService
    property Binding colorModeBinding: Binding { target: Theme; property: "colorMode"; value: configService.colorMode }
    property Binding accentBinding: Binding { target: Theme; property: "primary"; value: configService.accentColor }
    property Binding touchBinding: Binding { target: Theme; property: "touchMode"; value: configService.touchMode }
    property Binding fontFamBinding: Binding { target: Theme; property: "fontFamily"; value: configService.fontFamily }
    property Binding fontSizeBinding: Binding { target: Theme; property: "fontBaseSize"; value: configService.fontSize }
    property Binding fontScaleBinding: Binding { target: Theme; property: "fontScale"; value: configService.fontScale }
    property Binding animBinding: Binding { target: Theme; property: "animationsEnabled"; value: configService.animationsEnabled }
    property Binding ambientBinding: Binding { target: Theme; property: "ambientAnimations"; value: configService.ambientAnimations }
    property Binding desktopActiveBinding: Binding { target: Theme; property: "desktopActive"; value: !windowManager.hasMaximizedWindow && !shellState.launcherOpen && !shellState.settingsOpen && !shellState.filesOpen && !Theme.windowDragging }
    property Binding reduceMotionBinding: Binding { target: Theme; property: "reduceMotion"; value: configService.reduceMotion }
    property Binding animIntensityBinding: Binding { target: Theme; property: "animationIntensity"; value: configService.animationIntensity }
    property Binding animSpeedBinding: Binding { target: Theme; property: "animationSpeed"; value: configService.animationSpeed }

    property DesktopLayer desktopLayer: DesktopLayer {
        x: shell.screenX
        y: shell.screenY
        width: shell.screenW
        height: shell.screenH
        topReserved: shell.reservedTop
        bottomReserved: shell.reservedBottom
        onDesktopInteracted: windowManager.enforceShellStacking(shell.dockShouldShow)
    }

    // Lightweight 8px edge reveal strip active only when auto/intelligent hide conceals the dock
    // Supports both pointer hover and touch swipe reveal on bottom or top edge
    property Window dockEdgeTrigger: Window {
        id: edgeTriggerWin
        x: shell.screenX
        y: shell.isTopPanel ? shell.screenY : (shell.screenY + shell.screenH - 8)
        width: shell.screenW
        height: 8
        visible: (configService.panelVisibility === "auto" || configService.panelVisibility === "intelligent") && !shell.dockShouldShow
        color: "transparent"
        flags: Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint | Qt.ToolTip | Qt.WindowDoesNotAcceptFocus
        title: "Krane Dock Edge"

        onVisibleChanged: {
            if (visible) {
                windowManager.configureOverlayWindow(edgeTriggerWin, true, true, "dock")
                windowManager.raiseWindow(edgeTriggerWin)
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
                if (!active) {
                    if (shell.isTopPanel && translation.y > 10) {
                        shell.dockEdgeRevealed = true
                    } else if (!shell.isTopPanel && translation.y < -10) {
                        shell.dockEdgeRevealed = true
                    }
                }
            }
        }
    }

    property BottomPanel bottomPanel: BottomPanel {
        x: shell.screenX + Math.round((shell.screenW - shell.targetPanelW) / 2)
        y: shell.isTopPanel
            ? (shell.screenY + shell.panelEdgeGap)
            : (shell.screenY + shell.screenH - shell.panelH - shell.panelEdgeGap)
        width: shell.targetPanelW
        height: shell.panelH
        panelEdge: shell.panelPos
        strutHeight: shell.reservedEdge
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
        height: Math.max(420, shell.screenH - shell.popupTopOffset - shell.popupBottomOffset - (shell.isLandscape ? 28 : 20))
        x: shell.screenX + Math.round((shell.screenW - width) / 2)
        y: shell.isTopPanel
            ? (shell.screenY + shell.popupTopOffset)
            : (shell.screenY + shell.screenH - shell.popupBottomOffset - height)
    }

    property CommandPalette commandPalette: CommandPalette {
        width: Math.min(600, shell.screenW - 32)
        x: shell.screenX + Math.round((shell.screenW - width) / 2)
        y: shell.screenY + shell.reservedTop + Math.round((shell.screenH - shell.reservedTop - shell.reservedBottom - height) * 0.22)
    }

    property ControlCenter controlCenter: ControlCenter {
        width: Math.min(420, shell.screenW - 24)
        maxAllowedHeight: shell.screenH - shell.popupTopOffset - shell.popupBottomOffset - 16
        x: shell.screenX + Math.min(shell.screenW - width - 12, (shell.bottomPanel.x - shell.screenX) + shell.bottomPanel.width - width)
        y: shell.isTopPanel
            ? (shell.screenY + shell.popupTopOffset)
            : (shell.screenY + shell.screenH - shell.popupBottomOffset - height)
    }

    property NotificationSidebar notificationSidebar: NotificationSidebar {
        width: Math.min(420, shell.screenW)
        x: shell.screenX + shell.screenW - width
        y: shell.screenY + shell.reservedTop
        height: shell.screenH - shell.reservedTop - shell.reservedBottom
    }

    property SettingsWindow settingsWindow: SettingsWindow {
        width: Math.min(shell.isLandscape ? 980 : 780, shell.screenW - 32)
        height: Math.min(shell.isLandscape ? 720 : 860, shell.screenH - shell.reservedTop - shell.reservedBottom - 36)
        x: shell.screenX + Math.round((shell.screenW - width) / 2)
        y: shell.screenY + shell.reservedTop + Math.max(16, Math.round((shell.screenH - shell.reservedTop - shell.reservedBottom - height) / 2))
    }

    property FilesWindow filesWindow: FilesWindow {
        width: Math.min(shell.isLandscape ? 1040 : 820, shell.screenW - 32)
        height: Math.min(shell.isLandscape ? 700 : 880, shell.screenH - shell.reservedTop - shell.reservedBottom - 36)
        x: shell.screenX + Math.round((shell.screenW - width) / 2)
        y: shell.screenY + shell.reservedTop + Math.max(16, Math.round((shell.screenH - shell.reservedTop - shell.reservedBottom - height) / 2))
    }

    property ToastOverlay toastOverlay: ToastOverlay {
        width: Math.min(384, shell.screenW - 28)
        x: shell.screenX + shell.screenW - width - 16
        y: shell.isTopPanel
            ? (shell.screenY + shell.popupTopOffset + 6)
            : (shell.screenY + shell.screenH - shell.popupBottomOffset - height - 6)
    }

    property OsdPopup osdPopup: OsdPopup {
        x: shell.screenX + Math.round((shell.screenW - width) / 2)
        y: shell.isTopPanel
            ? (shell.screenY + shell.popupTopOffset + 42)
            : (shell.screenY + shell.screenH - shell.popupBottomOffset - height - 48)
    }
}
