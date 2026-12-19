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
    readonly property int panelH: configService.panelHeight

    // Keep global Theme synchronized with persistent configService preferences
    property Binding accentBinding: Binding {
        target: Theme
        property: "primary"
        value: configService.accentColor
    }
    property Binding touchBinding: Binding {
        target: Theme
        property: "touchMode"
        value: configService.touchMode
    }
    property Binding animBinding: Binding {
        target: Theme
        property: "animationsEnabled"
        value: configService.animationsEnabled
    }

    property DesktopLayer desktopLayer: DesktopLayer {
        x: shell.screenX
        y: shell.screenY
        width: shell.screenW
        height: shell.screenH
        bottomReserved: shell.panelH
    }

    property BottomPanel bottomPanel: BottomPanel {
        x: shell.screenX
        y: shell.screenY + shell.screenH - shell.panelH
        width: shell.screenW
        height: shell.panelH
    }

    property StartDrawer startDrawer: StartDrawer {
        width: Math.min(460, shell.screenW - 16)
        height: Math.min(580, shell.screenH - shell.panelH - 16)
        x: shell.screenX + 8
        y: shell.screenY + shell.screenH - shell.panelH - height - 8
    }

    property CommandPalette commandPalette: CommandPalette {
        width: Math.min(540, shell.screenW - 24)
        x: shell.screenX + Math.round((shell.screenW - width) / 2)
        y: shell.screenY + Math.round((shell.screenH - shell.panelH - height) * 0.25)
    }

    property ControlCenter controlCenter: ControlCenter {
        width: Math.min(372, shell.screenW - 16)
        maxAllowedHeight: shell.screenH - shell.panelH - 16
        x: shell.screenX + shell.screenW - width - 8
        y: shell.screenY + shell.screenH - shell.panelH - height - 8
    }

    property NotificationSidebar notificationSidebar: NotificationSidebar {
        width: Math.min(372, shell.screenW)
        x: shell.screenX + shell.screenW - width
        y: shell.screenY
        height: shell.screenH - shell.panelH
    }

    property ToastOverlay toastOverlay: ToastOverlay {
        width: Math.min(344, shell.screenW - 24)
        x: shell.screenX + shell.screenW - width - 12
        y: shell.screenY + shell.screenH - shell.panelH - height - 12
    }

    property OsdPopup osdPopup: OsdPopup {
        x: shell.screenX + Math.round((shell.screenW - width) / 2)
        y: shell.screenY + shell.screenH - shell.panelH - height - 48
    }
}
