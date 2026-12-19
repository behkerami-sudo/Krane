import QtQuick
import QtQuick.Window
import KraneNext

QtObject {
    id: shell

    readonly property var targetScreen: Qt.application.screens.length > 0 ? Qt.application.screens[0] : null
    readonly property int screenX: targetScreen ? targetScreen.virtualX : 0
    readonly property int screenY: targetScreen ? targetScreen.virtualY : 0
    readonly property int screenW: targetScreen ? targetScreen.width : 1280
    readonly property int screenH: targetScreen ? targetScreen.height : 720
    readonly property int panelH: configService.panelHeight

    // Keep accent color synchronized with configService
    property Binding accentBinding: Binding {
        target: Theme
        property: "primary"
        value: configService.accentColor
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
        x: shell.screenX + 8
        y: shell.screenY + shell.screenH - shell.panelH - height - 8
    }

    property CommandPalette commandPalette: CommandPalette {
        x: shell.screenX + Math.round((shell.screenW - width) / 2)
        y: shell.screenY + Math.round((shell.screenH - shell.panelH - height) * 0.28)
    }

    property ControlCenter controlCenter: ControlCenter {
        x: shell.screenX + shell.screenW - width - 8
        y: shell.screenY + shell.screenH - shell.panelH - height - 8
    }

    property NotificationSidebar notificationSidebar: NotificationSidebar {
        x: shell.screenX + shell.screenW - width
        y: shell.screenY
        height: shell.screenH - shell.panelH
    }

    property ToastOverlay toastOverlay: ToastOverlay {
        x: shell.screenX + shell.screenW - width - 12
        y: shell.screenY + shell.screenH - shell.panelH - height - 12
    }

    property OsdPopup osdPopup: OsdPopup {
        x: shell.screenX + Math.round((shell.screenW - width) / 2)
        y: shell.screenY + shell.screenH - shell.panelH - height - 48
    }
}
