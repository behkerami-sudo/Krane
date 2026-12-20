import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Window
import KraneNext

// Flat Material geometric native file manager for Krane Next.
// Lightweight Qt 6 / QML UI designed for 10.1" tablet touch with PCManFM-Qt fallback.
Window {
    id: filesWin
    width: 1040
    height: 700
    property bool isOpen: shellState.filesOpen
    property bool closing: false
    property bool isMaximized: false
    property var savedGeom: ({ x: 0, y: 0, w: 1040, h: 700 })

    // Inline state for touch-friendly non-blocking dialogs
    property string selectedPath: ""
    property string selectedName: ""
    property bool selectedIsDir: false
    property bool newFolderOpen: false
    property bool renameOpen: false
    property bool deleteConfirmOpen: false

    readonly property bool compactLayout: width < 720
    readonly property int sidebarWidth: compactLayout ? 0 : 216

    visible: false
    color: "transparent"
    flags: Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint | Qt.Tool
    title: "Krane Files"

    function openWindow() {
        closeTimer.stop()
        closing = false
        clearInlinePanels()
        fileManager.refresh()
        visible = true
        windowManager.configureOverlayWindow(filesWin, true, false, "dialog")
        requestActivate()
        card.opacity = 1.0
        card.scale = 1.0
    }

    function closeWindow() {
        if (!visible || closing) return
        if (!Theme.motionActive) {
            visible = false
            return
        }
        closing = true
        card.opacity = 0.0
        card.scale = Theme.popupStartScale
        closeTimer.interval = Theme.animNormal + 10
        closeTimer.restart()
    }

    function toggleMaximize() {
        const scr = filesWin.screen || (Qt.application.screens.length > 0 ? Qt.application.screens[0] : null)
        if (!scr) return
        if (!isMaximized) {
            savedGeom = { x: filesWin.x, y: filesWin.y, w: filesWin.width, h: filesWin.height }
            filesWin.x = scr.virtualX
            filesWin.y = scr.virtualY
            filesWin.width = scr.width
            filesWin.height = scr.height
            isMaximized = true
        } else {
            filesWin.x = savedGeom.x
            filesWin.y = savedGeom.y
            filesWin.width = savedGeom.w
            filesWin.height = savedGeom.h
            isMaximized = false
        }
    }

    function clearInlinePanels() {
        newFolderOpen = false
        renameOpen = false
        deleteConfirmOpen = false
    }

    function selectEntry(entry) {
        selectedPath = entry.path || ""
        selectedName = entry.name || ""
        selectedIsDir = entry.isDir === true
        deleteConfirmOpen = false
        renameOpen = false
    }

    onIsOpenChanged: {
        if (isOpen) openWindow()
        else closeWindow()
    }

    Timer {
        id: closeTimer
        repeat: false
        onTriggered: {
            filesWin.closing = false
            filesWin.visible = false
        }
    }

    GlassCard {
        id: card
        anchors.fill: parent
        radius: (configService.windowRoundedCorners && !filesWin.isMaximized) ? Theme.radiusXl : 0
        opacity: 0.0
        scale: Theme.popupStartScale
        transformOrigin: Item.Center
        clip: true

        Behavior on opacity { NumberAnimation { duration: Theme.animNormal; easing.type: Theme.easeOut } }
        Behavior on scale { NumberAnimation { duration: Theme.animNormal; easing.type: Theme.easeOut } }

        Column {
            anchors.fill: parent

            WindowTitleBar {
                id: titleBar
                width: parent.width
                targetWindow: filesWin
                title: "Files"
                subtitle: fileManager.currentPath
                iconName: "system-file-manager"
                active: true
                maximized: filesWin.isMaximized
                onMinimizeClicked: shellState.closeAllPopups()
                onMaximizeClicked: filesWin.toggleMaximize()
                onCloseClicked: shellState.closeAllPopups()
                onDragMoved: (targetX, targetY) => {
                    filesWin.x = targetX
                    filesWin.y = targetY
                }

                ActionButton {
                    iconName: "system-file-manager"
                    text: filesWin.compactLayout ? "" : "Open in PCManFM-Qt"
                    implicitHeight: 34
                    horizontalPadding: 10
                    onClicked: fileManager.openInPcmanfm()
                }
            }

            // Navigation & Quick Actions Toolbar
            Rectangle {
                id: toolbar
                width: parent.width
                height: 54
                color: Theme.bgSurface

                Rectangle {
                    anchors.bottom: parent.bottom
                    anchors.left: parent.left
                    anchors.right: parent.right
                    height: 1
                    color: Theme.borderSubtle
                }

                Row {
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    anchors.rightMargin: 12
                    spacing: 6

                    ActionButton {
                        glyph: "←"
                        enabled: fileManager.canGoBack
                        opacity: enabled ? 1.0 : 0.42
                        implicitHeight: 38
                        horizontalPadding: 11
                        anchors.verticalCenter: parent.verticalCenter
                        onClicked: {
                            filesWin.clearInlinePanels()
                            filesWin.selectedPath = ""
                            fileManager.goBack()
                        }
                    }

                    ActionButton {
                        glyph: "→"
                        enabled: fileManager.canGoForward
                        opacity: enabled ? 1.0 : 0.42
                        implicitHeight: 38
                        horizontalPadding: 11
                        anchors.verticalCenter: parent.verticalCenter
                        onClicked: {
                            filesWin.clearInlinePanels()
                            filesWin.selectedPath = ""
                            fileManager.goForward()
                        }
                    }

                    ActionButton {
                        glyph: "↑"
                        enabled: fileManager.canGoUp
                        opacity: enabled ? 1.0 : 0.42
                        implicitHeight: 38
                        horizontalPadding: 11
                        anchors.verticalCenter: parent.verticalCenter
                        onClicked: {
                            filesWin.clearInlinePanels()
                            filesWin.selectedPath = ""
                            fileManager.goUp()
                        }
                    }

                    ActionButton {
                        glyph: "↻"
                        implicitHeight: 38
                        horizontalPadding: 11
                        anchors.verticalCenter: parent.verticalCenter
                        onClicked: fileManager.refresh()
                    }

                    // Clickable breadcrumb bar
                    Rectangle {
                        height: 38
                        width: Math.max(120, parent.width - (filesWin.compactLayout ? 340 : 490))
                        radius: Theme.radiusMd
                        color: Theme.bgCard
                        border.width: 1
                        border.color: Theme.borderSubtle
                        anchors.verticalCenter: parent.verticalCenter
                        clip: true

                        Flickable {
                            anchors.fill: parent
                            anchors.leftMargin: 8
                            anchors.rightMargin: 8
                            contentWidth: crumbRow.implicitWidth
                            flickableDirection: Flickable.HorizontalFlick
                            boundsBehavior: Flickable.StopAtBounds

                            Row {
                                id: crumbRow
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 4

                                Repeater {
                                    model: fileManager.breadcrumbs
                                    delegate: Row {
                                        required property var modelData
                                        required property int index
                                        spacing: 4
                                        anchors.verticalCenter: parent.verticalCenter

                                        Text {
                                            visible: index > 0
                                            text: "/"
                                            color: Theme.textMuted
                                            font.family: Theme.fontFamily
                                            font.pixelSize: Theme.fontXs
                                            anchors.verticalCenter: parent.verticalCenter
                                        }

                                        Rectangle {
                                            height: 26
                                            width: crumbText.implicitWidth + 14
                                            radius: Theme.radiusSm
                                            color: crumbMouse.containsMouse ? Theme.bgSurfaceHover : "transparent"

                                            Text {
                                                id: crumbText
                                                anchors.centerIn: parent
                                                text: modelData.label
                                                color: (index === fileManager.breadcrumbs.length - 1) ? Theme.textPrimary : Theme.textSecondary
                                                font.family: Theme.fontFamily
                                                font.pixelSize: Theme.fontXs
                                                font.weight: (index === fileManager.breadcrumbs.length - 1) ? Font.DemiBold : Font.Medium
                                            }

                                            MouseArea {
                                                id: crumbMouse
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: {
                                                    filesWin.clearInlinePanels()
                                                    filesWin.selectedPath = ""
                                                    fileManager.navigateTo(modelData.path)
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // Search filter input
                    TextField {
                        id: searchInput
                        visible: !filesWin.compactLayout
                        width: 152
                        height: 38
                        anchors.verticalCenter: parent.verticalCenter
                        placeholderText: "Filter..."
                        text: fileManager.filterText
                        color: Theme.textPrimary
                        placeholderTextColor: Theme.textMuted
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontXs
                        leftPadding: 10
                        rightPadding: 10
                        background: Rectangle {
                            radius: Theme.radiusMd
                            color: Theme.bgCard
                            border.width: 1
                            border.color: searchInput.activeFocus ? Theme.primary : Theme.borderSubtle
                        }
                        onTextChanged: fileManager.filterText = text
                    }

                    ActionButton {
                        text: fileManager.viewMode === "grid" ? "List" : "Grid"
                        implicitHeight: 38
                        horizontalPadding: 10
                        anchors.verticalCenter: parent.verticalCenter
                        onClicked: fileManager.viewMode = (fileManager.viewMode === "grid" ? "list" : "grid")
                    }

                    ActionButton {
                        text: fileManager.showHidden ? "Dotfiles" : "Clean"
                        active: fileManager.showHidden
                        implicitHeight: 38
                        horizontalPadding: 10
                        anchors.verticalCenter: parent.verticalCenter
                        onClicked: fileManager.showHidden = !fileManager.showHidden
                    }
                }
            }

            // Secondary actions & contextual inline bars
            Rectangle {
                width: parent.width
                height: 46
                color: Theme.bgCard

                Rectangle {
                    anchors.bottom: parent.bottom
                    anchors.left: parent.left
                    anchors.right: parent.right
                    height: 1
                    color: Theme.borderSubtle
                }

                Row {
                    anchors.left: parent.left
                    anchors.leftMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 6

                    ActionButton {
                        text: "+ Folder"
                        active: filesWin.newFolderOpen
                        implicitHeight: 32
                        horizontalPadding: 10
                        onClicked: {
                            filesWin.renameOpen = false
                            filesWin.deleteConfirmOpen = false
                            filesWin.newFolderOpen = !filesWin.newFolderOpen
                            if (filesWin.newFolderOpen) {
                                newFolderField.text = ""
                                newFolderField.forceActiveFocus()
                            }
                        }
                    }

                    ActionButton {
                        visible: fileManager.clipboardPath.length > 0
                        text: fileManager.clipboardIsCut ? "Move Here" : "Paste"
                        active: true
                        implicitHeight: 32
                        horizontalPadding: 10
                        onClicked: fileManager.pasteHere()
                    }

                    Rectangle {
                        visible: filesWin.selectedPath.length > 0
                        width: 1
                        height: 20
                        color: Theme.borderSubtle
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    ActionButton {
                        visible: filesWin.selectedPath.length > 0
                        text: "Open"
                        implicitHeight: 32
                        horizontalPadding: 10
                        onClicked: fileManager.openEntry(filesWin.selectedPath)
                    }

                    ActionButton {
                        visible: filesWin.selectedPath.length > 0
                        text: "Copy"
                        implicitHeight: 32
                        horizontalPadding: 10
                        onClicked: fileManager.copyEntry(filesWin.selectedPath)
                    }

                    ActionButton {
                        visible: filesWin.selectedPath.length > 0
                        text: "Cut"
                        implicitHeight: 32
                        horizontalPadding: 10
                        onClicked: fileManager.cutEntry(filesWin.selectedPath)
                    }

                    ActionButton {
                        visible: filesWin.selectedPath.length > 0
                        text: "Rename"
                        active: filesWin.renameOpen
                        implicitHeight: 32
                        horizontalPadding: 10
                        onClicked: {
                            filesWin.newFolderOpen = false
                            filesWin.deleteConfirmOpen = false
                            filesWin.renameOpen = !filesWin.renameOpen
                            if (filesWin.renameOpen) {
                                renameField.text = filesWin.selectedName
                                renameField.forceActiveFocus()
                            }
                        }
                    }

                    ActionButton {
                        visible: filesWin.selectedPath.length > 0
                        text: "Delete"
                        danger: true
                        implicitHeight: 32
                        horizontalPadding: 10
                        onClicked: {
                            filesWin.newFolderOpen = false
                            filesWin.renameOpen = false
                            filesWin.deleteConfirmOpen = !filesWin.deleteConfirmOpen
                        }
                    }
                }

                Text {
                    anchors.right: parent.right
                    anchors.rightMargin: 14
                    anchors.verticalCenter: parent.verticalCenter
                    text: fileManager.entryCount + (fileManager.entryCount === 1 ? " item" : " items")
                    color: Theme.textMuted
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontXs
                }
            }

            // Inline New Folder prompt bar
            Rectangle {
                visible: filesWin.newFolderOpen
                width: parent.width
                height: 50
                color: Theme.bgSidebar

                Row {
                    anchors.fill: parent
                    anchors.leftMargin: 14
                    anchors.rightMargin: 14
                    spacing: 8

                    Text {
                        text: "New folder:"
                        color: Theme.textPrimary
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontXs
                        font.weight: Font.DemiBold
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    TextField {
                        id: newFolderField
                        width: Math.min(300, parent.width - 260)
                        height: 34
                        anchors.verticalCenter: parent.verticalCenter
                        placeholderText: "Folder name"
                        color: Theme.textPrimary
                        placeholderTextColor: Theme.textMuted
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontXs
                        leftPadding: 10
                        background: Rectangle {
                            radius: Theme.radiusSm
                            color: Theme.bgCard
                            border.width: 1
                            border.color: newFolderField.activeFocus ? Theme.primary : Theme.borderSubtle
                        }
                        onAccepted: {
                            if (fileManager.createFolder(text)) {
                                filesWin.newFolderOpen = false
                                text = ""
                            }
                        }
                    }

                    ActionButton {
                        text: "Create"
                        active: true
                        implicitHeight: 34
                        anchors.verticalCenter: parent.verticalCenter
                        onClicked: {
                            if (fileManager.createFolder(newFolderField.text)) {
                                filesWin.newFolderOpen = false
                                newFolderField.text = ""
                            }
                        }
                    }

                    ActionButton {
                        text: "Cancel"
                        implicitHeight: 34
                        anchors.verticalCenter: parent.verticalCenter
                        onClicked: filesWin.newFolderOpen = false
                    }
                }
            }

            // Inline Rename prompt bar
            Rectangle {
                visible: filesWin.renameOpen && filesWin.selectedPath.length > 0
                width: parent.width
                height: 50
                color: Theme.bgSidebar

                Row {
                    anchors.fill: parent
                    anchors.leftMargin: 14
                    anchors.rightMargin: 14
                    spacing: 8

                    Text {
                        text: "Rename to:"
                        color: Theme.textPrimary
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontXs
                        font.weight: Font.DemiBold
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    TextField {
                        id: renameField
                        width: Math.min(320, parent.width - 260)
                        height: 34
                        anchors.verticalCenter: parent.verticalCenter
                        color: Theme.textPrimary
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontXs
                        leftPadding: 10
                        background: Rectangle {
                            radius: Theme.radiusSm
                            color: Theme.bgCard
                            border.width: 1
                            border.color: renameField.activeFocus ? Theme.primary : Theme.borderSubtle
                        }
                        onAccepted: {
                            if (fileManager.renameEntry(filesWin.selectedPath, text)) {
                                filesWin.renameOpen = false
                                filesWin.selectedPath = ""
                            }
                        }
                    }

                    ActionButton {
                        text: "Save"
                        active: true
                        implicitHeight: 34
                        anchors.verticalCenter: parent.verticalCenter
                        onClicked: {
                            if (fileManager.renameEntry(filesWin.selectedPath, renameField.text)) {
                                filesWin.renameOpen = false
                                filesWin.selectedPath = ""
                            }
                        }
                    }

                    ActionButton {
                        text: "Cancel"
                        implicitHeight: 34
                        anchors.verticalCenter: parent.verticalCenter
                        onClicked: filesWin.renameOpen = false
                    }
                }
            }

            // Inline Delete Confirmation bar
            Rectangle {
                visible: filesWin.deleteConfirmOpen && filesWin.selectedPath.length > 0
                width: parent.width
                height: 50
                color: Theme.primarySoft

                Row {
                    anchors.fill: parent
                    anchors.leftMargin: 14
                    anchors.rightMargin: 14
                    spacing: 10

                    Text {
                        text: "Move \"" + filesWin.selectedName + "\" to Trash (or delete if unsupported)?"
                        color: Theme.textPrimary
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontXs
                        font.weight: Font.DemiBold
                        elide: Text.ElideMiddle
                        width: Math.max(120, parent.width - 200)
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    ActionButton {
                        text: "Confirm"
                        danger: true
                        implicitHeight: 34
                        anchors.verticalCenter: parent.verticalCenter
                        onClicked: {
                            if (fileManager.deleteEntry(filesWin.selectedPath)) {
                                filesWin.selectedPath = ""
                                filesWin.selectedName = ""
                            }
                            filesWin.deleteConfirmOpen = false
                        }
                    }

                    ActionButton {
                        text: "Cancel"
                        implicitHeight: 34
                        anchors.verticalCenter: parent.verticalCenter
                        onClicked: filesWin.deleteConfirmOpen = false
                    }
                }
            }

            // Inline status / error toast strip
            Rectangle {
                visible: fileManager.lastError.length > 0 || fileManager.statusText.length > 0
                width: parent.width
                height: 30
                color: fileManager.lastError.length > 0 ? Theme.primarySoft : Theme.bgSurface

                Text {
                    anchors.left: parent.left
                    anchors.leftMargin: 14
                    anchors.right: dismissBtn.left
                    anchors.rightMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    text: fileManager.lastError.length > 0 ? fileManager.lastError : fileManager.statusText
                    color: fileManager.lastError.length > 0 ? Theme.danger : Theme.textSecondary
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontXs
                    elide: Text.ElideRight
                }

                Text {
                    id: dismissBtn
                    visible: fileManager.lastError.length > 0
                    anchors.right: parent.right
                    anchors.rightMargin: 14
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Dismiss"
                    color: Theme.primary
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontXs
                    font.weight: Font.DemiBold
                    MouseArea {
                        anchors.fill: parent
                        anchors.margins: -6
                        cursorShape: Qt.PointingHandCursor
                        onClicked: fileManager.clearError()
                    }
                }
            }

            // Main body: Places sidebar + Grid / List directory view
            Row {
                width: parent.width
                height: parent.height
                    - titleBar.height
                    - toolbar.height
                    - 46
                    - (filesWin.newFolderOpen ? 50 : 0)
                    - ((filesWin.renameOpen && filesWin.selectedPath.length > 0) ? 50 : 0)
                    - ((filesWin.deleteConfirmOpen && filesWin.selectedPath.length > 0) ? 50 : 0)
                    - ((fileManager.lastError.length > 0 || fileManager.statusText.length > 0) ? 30 : 0)

                // Sidebar: Quick Locations & Storage Usage Bars
                Rectangle {
                    visible: !filesWin.compactLayout
                    width: filesWin.sidebarWidth
                    height: parent.height
                    color: Theme.bgSidebar

                    Rectangle {
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.bottom: parent.bottom
                        width: 1
                        color: Theme.borderSubtle
                    }

                    Flickable {
                        anchors.fill: parent
                        anchors.margins: 10
                        contentHeight: placesCol.implicitHeight + 12
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds

                        Column {
                            id: placesCol
                            width: parent.width
                            spacing: 4

                            Text {
                                text: "LOCATIONS"
                                color: Theme.textMuted
                                font.family: Theme.fontFamily
                                font.pixelSize: 10
                                font.weight: Font.Bold
                                font.letterSpacing: 1.0
                                leftPadding: 8
                                bottomPadding: 2
                            }

                            Repeater {
                                model: fileManager.places
                                delegate: Rectangle {
                                    id: placeRow
                                    required property var modelData
                                    readonly property bool active: fileManager.currentPath === modelData.path
                                    width: parent.width
                                    height: modelData.group === "storage" ? 54 : 42
                                    radius: Theme.radiusMd
                                    color: active
                                        ? Theme.tileContrastBg
                                        : (placeMouse.containsMouse ? Theme.bgSurfaceHover : "transparent")

                                    Column {
                                        anchors.fill: parent
                                        anchors.leftMargin: 10
                                        anchors.rightMargin: 10
                                        anchors.topMargin: modelData.group === "storage" ? 8 : 0
                                        spacing: 4

                                        Row {
                                            width: parent.width
                                            height: modelData.group === "storage" ? 24 : parent.height
                                            spacing: 10

                                            AppIcon {
                                                iconName: placeRow.modelData.icon
                                                size: Theme.iconSm
                                                anchors.verticalCenter: parent.verticalCenter
                                            }

                                            Column {
                                                width: parent.width - 30
                                                anchors.verticalCenter: parent.verticalCenter
                                                spacing: 0

                                                Text {
                                                    width: parent.width
                                                    text: placeRow.modelData.label
                                                    color: placeRow.active ? Theme.tileContrastText : Theme.textPrimary
                                                    font.family: Theme.fontFamily
                                                    font.pixelSize: Theme.fontXs
                                                    font.weight: placeRow.active ? Font.DemiBold : Font.Medium
                                                    elide: Text.ElideRight
                                                }

                                                Text {
                                                    visible: placeRow.modelData.group === "storage" && placeRow.modelData.detail.length > 0
                                                    text: placeRow.modelData.detail
                                                    color: placeRow.active ? Theme.tileContrastText : Theme.textMuted
                                                    opacity: placeRow.active ? 0.75 : 1.0
                                                    font.family: Theme.fontFamily
                                                    font.pixelSize: 10
                                                }
                                            }
                                        }

                                        // Minimal storage capacity bar
                                        Rectangle {
                                            visible: placeRow.modelData.group === "storage" && placeRow.modelData.usedFraction >= 0
                                            width: parent.width
                                            height: 4
                                            radius: 2
                                            color: placeRow.active ? "#44FFFFFF" : Theme.bgTrack

                                            Rectangle {
                                                width: Math.max(4, parent.width * Math.max(0, Math.min(1, placeRow.modelData.usedFraction)))
                                                height: parent.height
                                                radius: 2
                                                color: Theme.primary
                                            }
                                        }
                                    }

                                    MouseArea {
                                        id: placeMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            filesWin.clearInlinePanels()
                                            filesWin.selectedPath = ""
                                            fileManager.navigateTo(placeRow.modelData.path)
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                // Content area: Grid View or List View
                Item {
                    width: parent.width - filesWin.sidebarWidth
                    height: parent.height
                    clip: true

                    // Empty folder placeholder
                    Column {
                        visible: fileManager.entryCount === 0
                        anchors.centerIn: parent
                        spacing: 8

                        AppIcon {
                            anchors.horizontalCenter: parent.horizontalCenter
                            iconName: "folder-open"
                            size: 48
                            opacity: 0.55
                        }
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: fileManager.filterText.length > 0 ? "No matching items" : "Folder is empty"
                            color: Theme.textSecondary
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontMd
                            font.weight: Font.Medium
                        }
                    }

                    // Grid view with lightweight async image thumbnails
                    GridView {
                        id: gridView
                        visible: fileManager.viewMode === "grid" && fileManager.entryCount > 0
                        anchors.fill: parent
                        anchors.margins: 12
                        cellWidth: Math.max(122, Math.floor(width / Math.max(3, Math.floor(width / 136))))
                        cellHeight: 132
                        model: fileManager.entries
                        boundsBehavior: Flickable.StopAtBounds
                        cacheBuffer: 260
                        ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

                        delegate: Item {
                            id: gridTile
                            required property var modelData
                            readonly property bool selected: filesWin.selectedPath === modelData.path
                            width: gridView.cellWidth
                            height: gridView.cellHeight

                            Rectangle {
                                anchors.fill: parent
                                anchors.margins: 5
                                radius: Theme.radiusLg
                                color: gridTile.selected
                                    ? Theme.primarySoft
                                    : (tileMouse.containsMouse ? Theme.bgSurfaceHover : Theme.bgCard)
                                border.width: 1
                                border.color: gridTile.selected ? Theme.primary : Theme.borderSubtle

                                Column {
                                    anchors.centerIn: parent
                                    width: parent.width - 14
                                    spacing: 6

                                    Item {
                                        width: 58
                                        height: 58
                                        anchors.horizontalCenter: parent.horizontalCenter

                                        // Scaled async thumbnail for images
                                        Image {
                                            id: thumbImg
                                            visible: gridTile.modelData.isImage === true && status === Image.Ready
                                            anchors.fill: parent
                                            source: gridTile.modelData.isImage === true ? ("file://" + gridTile.modelData.path) : ""
                                            fillMode: Image.PreserveAspectCrop
                                            asynchronous: true
                                            cache: true
                                            sourceSize: Qt.size(96, 96)
                                        }

                                        AppIcon {
                                            visible: !(gridTile.modelData.isImage === true && thumbImg.status === Image.Ready)
                                            anchors.centerIn: parent
                                            iconName: gridTile.modelData.iconName
                                            size: gridTile.modelData.isDir ? 48 : 42
                                        }
                                    }

                                    Text {
                                        width: parent.width
                                        horizontalAlignment: Text.AlignHCenter
                                        text: gridTile.modelData.name
                                        color: Theme.textPrimary
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontXs
                                        font.weight: gridTile.modelData.isDir ? Font.DemiBold : Font.Normal
                                        wrapMode: Text.WrapAnywhere
                                        maximumLineCount: 2
                                        elide: Text.ElideMiddle
                                    }

                                    Text {
                                        width: parent.width
                                        horizontalAlignment: Text.AlignHCenter
                                        text: gridTile.modelData.sizeText
                                        color: Theme.textMuted
                                        font.family: Theme.fontFamily
                                        font.pixelSize: 10
                                        elide: Text.ElideRight
                                    }
                                }

                                MouseArea {
                                    id: tileMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: filesWin.selectEntry(gridTile.modelData)
                                    onDoubleClicked: {
                                        filesWin.clearInlinePanels()
                                        filesWin.selectedPath = ""
                                        fileManager.openEntry(gridTile.modelData.path)
                                    }
                                    onPressAndHold: {
                                        filesWin.selectEntry(gridTile.modelData)
                                    }
                                }
                            }
                        }
                    }

                    // Touch-friendly List view (48px rows)
                    ListView {
                        id: listView
                        visible: fileManager.viewMode === "list" && fileManager.entryCount > 0
                        anchors.fill: parent
                        anchors.margins: 10
                        spacing: 4
                        model: fileManager.entries
                        boundsBehavior: Flickable.StopAtBounds
                        cacheBuffer: 240
                        ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

                        delegate: Rectangle {
                            id: listRow
                            required property var modelData
                            readonly property bool selected: filesWin.selectedPath === modelData.path
                            width: listView.width
                            height: 48
                            radius: Theme.radiusMd
                            color: selected
                                ? Theme.primarySoft
                                : (rowMouse.containsMouse ? Theme.bgSurfaceHover : Theme.bgCard)
                            border.width: 1
                            border.color: selected ? Theme.primary : Theme.borderSubtle

                            Row {
                                anchors.fill: parent
                                anchors.leftMargin: 12
                                anchors.rightMargin: 14
                                spacing: 12

                                AppIcon {
                                    iconName: listRow.modelData.iconName
                                    size: 26
                                    anchors.verticalCenter: parent.verticalCenter
                                }

                                Text {
                                    width: Math.max(120, parent.width - 230)
                                    text: listRow.modelData.name
                                    color: Theme.textPrimary
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.fontSm
                                    font.weight: listRow.modelData.isDir ? Font.DemiBold : Font.Normal
                                    elide: Text.ElideMiddle
                                    anchors.verticalCenter: parent.verticalCenter
                                }

                                Text {
                                    width: 74
                                    text: listRow.modelData.sizeText
                                    color: Theme.textSecondary
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.fontXs
                                    horizontalAlignment: Text.AlignRight
                                    anchors.verticalCenter: parent.verticalCenter
                                }

                                Text {
                                    width: 96
                                    text: listRow.modelData.modifiedText
                                    color: Theme.textMuted
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.fontXs
                                    horizontalAlignment: Text.AlignRight
                                    anchors.verticalCenter: parent.verticalCenter
                                }
                            }

                            MouseArea {
                                id: rowMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: filesWin.selectEntry(listRow.modelData)
                                onDoubleClicked: {
                                    filesWin.clearInlinePanels()
                                    filesWin.selectedPath = ""
                                    fileManager.openEntry(listRow.modelData.path)
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
