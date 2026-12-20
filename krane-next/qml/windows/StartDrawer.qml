import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Window
import KraneNext

Window {
    id: drawer
    width: 1200
    height: 900
    property bool isOpen: shellState.launcherOpen
    property bool closing: false
    visible: false
    color: "transparent"
    // Avoid Qt.Popup override-redirect grabs that can lock X11 touch input
    flags: Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint | Qt.Tool
    title: "Krane Next Programs"

    property string searchQuery: ""
    property string activeTab: "library" // "library" | "favorites" | "recent"
    property bool pinHintMode: false
    property bool recentExpanded: false
    property var collapsedSections: ({})
    property var expandedCategories: ({})
    property string confirmPowerAction: ""

    // Contextual menu target state
    property var menuApp: null
    property bool menuFromRecent: false

    readonly property bool isLandscape: width >= height
    readonly property int sidePadding: isLandscape ? 48 : 26
    readonly property int contentWidth: Math.max(280, drawerCard.width - sidePadding * 2)
    readonly property int targetCellWidth: Theme.touchMode ? (isLandscape ? 138 : 124) : 118
    readonly property int gridCols: Math.max(4, Math.min(10, Math.floor(contentWidth / targetCellWidth)))
    readonly property int cellWidth: Math.floor(contentWidth / gridCols)
    readonly property int iconSize: Theme.touchMode ? (isLandscape ? 58 : 50) : 46

    readonly property int recentCardWidth: isLandscape ? 204 : 176
    readonly property int recentCardHeight: isLandscape ? 146 : 132
    readonly property int recentPreviewCount: Math.max(3, Math.floor((contentWidth + 16) / (recentCardWidth + 16)))

    function isSectionCollapsed(key) {
        return collapsedSections[key] === true
    }

    function toggleSection(key) {
        const next = Object.assign({}, collapsedSections)
        next[key] = !isSectionCollapsed(key)
        collapsedSections = next
    }

    function isCategoryExpanded(key) {
        return expandedCategories[key] === true
    }

    function toggleCategoryExpanded(key) {
        const next = Object.assign({}, expandedCategories)
        next[key] = !isCategoryExpanded(key)
        expandedCategories = next
    }

    function launchAndClose(desktopId) {
        if (!desktopId || desktopId.length === 0) return
        appIndex.launchApp(desktopId)
        shellState.closeAllPopups()
    }

    function openAppContextMenu(appObj, fromRecent, sourceItem, localX, localY) {
        if (!appObj || !appObj.desktopId) return
        menuApp = appObj
        menuFromRecent = fromRecent
        const pt = sourceItem.mapToItem(drawerCard, localX, localY)
        appMenu.x = Math.max(14, Math.min(drawerCard.width - appMenu.width - 14, pt.x + 6))
        appMenu.y = Math.max(14, Math.min(drawerCard.height - appMenu.implicitHeight - 16, pt.y + 6))
        appMenu.open = true
    }

    onActiveChanged: {
        if (!active && visible && !closing) {
            appMenu.open = false
            shellState.closeAllPopups()
        }
    }

    onIsOpenChanged: {
        if (isOpen) {
            closeTimer.stop()
            closing = false
            appMenu.open = false
            confirmPowerAction = ""
            pinHintMode = false
            recentExpanded = false
            activeTab = "library"
            libraryScroll.contentY = 0
            visible = true
            windowManager.configureOverlayWindow(drawer, true, true, "popup")
            requestActivate()
            searchInput.forceActiveFocus()
            drawerCard.opacity = 1.0
            drawerCard.scale = 1.0
            drawerCard.yOffset = 0
        } else if (visible) {
            appMenu.open = false
            searchQuery = ""
            pinHintMode = false
            if (!Theme.motionActive) {
                visible = false
                return
            }
            closing = true
            drawerCard.opacity = 0.0
            drawerCard.scale = Theme.popupStartScale
            drawerCard.yOffset = 18
            closeTimer.interval = Theme.animFast + 10
            closeTimer.restart()
        }
    }

    Timer {
        id: closeTimer
        repeat: false
        onTriggered: {
            drawer.closing = false
            drawer.visible = false
        }
    }

    // Calm single translucent Programs surface (minimal borders, zero heavy shadows or sheen gradients)
    Rectangle {
        id: drawerCard
        anchors.fill: parent
        radius: Theme.radiusXl + 4
        color: windowManager.compositorActive ? Theme.bgPanel : Theme.bgPanelOpaque
        border.width: 1
        border.color: Theme.borderSubtle
        clip: true

        opacity: 0.0
        scale: Theme.popupStartScale
        property real yOffset: 14
        transformOrigin: Item.Bottom
        transform: Translate { y: drawerCard.yOffset }

        Behavior on opacity {
            NumberAnimation { duration: drawer.closing ? Theme.animFast : Theme.animSheet; easing.type: Theme.easeOut }
        }
        Behavior on scale {
            NumberAnimation {
                duration: drawer.closing ? Theme.animFast : Theme.animSheet
                easing.type: drawer.closing ? Theme.easeIn : Theme.easeEmphasized
            }
        }
        Behavior on yOffset {
            NumberAnimation {
                duration: drawer.closing ? Theme.animFast : Theme.animSheet
                easing.type: drawer.closing ? Theme.easeIn : Theme.easeEmphasized
            }
        }

        // Dismiss context menu if tapping empty canvas
        MouseArea {
            anchors.fill: parent
            z: 0
            onClicked: {
                if (appMenu.open) appMenu.open = false
            }
        }

        Column {
            anchors.fill: parent
            z: 1

            // =================================================================
            // Top Spatial Header: "Programs" + floating glass tab capsule + Search
            // =================================================================
            Item {
                id: headerBar
                width: parent.width
                height: drawer.isLandscape ? 104 : 138

                // Swipe down on the header band to dismiss cleanly on touch
                DragHandler {
                    target: null
                    xAxis.enabled: false
                    yAxis.enabled: true
                    onActiveChanged: {
                        if (!active && translation.y > 70) {
                            shellState.closeAllPopups()
                        }
                    }
                }

                // Title on top-left
                Text {
                    id: headerTitle
                    anchors.left: parent.left
                    anchors.leftMargin: drawer.sidePadding
                    anchors.top: drawer.isLandscape ? undefined : parent.top
                    anchors.topMargin: drawer.isLandscape ? 0 : 22
                    anchors.verticalCenter: drawer.isLandscape ? parent.verticalCenter : undefined
                    text: drawer.pinHintMode ? "Add to Favorites" : "Programs"
                    color: Theme.textPrimary
                    font.family: Theme.fontFamily
                    font.pixelSize: drawer.isLandscape ? 38 : 30
                    font.weight: Font.Light
                    font.letterSpacing: -0.6
                }

                // Flat segmented pill switcher (Library / Favorites / Recent)
                Rectangle {
                    id: viewCapsule
                    visible: !drawer.pinHintMode && drawer.searchQuery.length === 0
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.verticalCenter: drawer.isLandscape ? parent.verticalCenter : undefined
                    anchors.bottom: drawer.isLandscape ? undefined : parent.bottom
                    anchors.bottomMargin: drawer.isLandscape ? 0 : 12
                    height: Theme.touchMode ? 42 : 36
                    width: capsuleRow.implicitWidth + 8
                    radius: height / 2
                    color: Theme.bgControl

                    Row {
                        id: capsuleRow
                        anchors.centerIn: parent
                        spacing: 3

                        Repeater {
                            model: [
                                { id: "library", label: "Library" },
                                { id: "favorites", label: "Favorites" },
                                { id: "recent", label: "Recent" }
                            ]
                            delegate: Rectangle {
                                required property var modelData
                                readonly property bool selected: drawer.activeTab === modelData.id
                                height: viewCapsule.height - 6
                                width: Math.max(82, tabLabel.implicitWidth + 28)
                                radius: height / 2
                                color: selected
                                    ? (Theme.isLight ? Theme.bgSurfaceElevated : Theme.bgSurfaceHover)
                                    : (tabMouse.containsMouse ? Theme.bgCard : "transparent")
                                border.width: selected ? 1 : 0
                                border.color: selected ? Theme.borderSubtle : "transparent"

                                Behavior on color { ColorAnimation { duration: Theme.animFast } }

                                Text {
                                    id: tabLabel
                                    anchors.centerIn: parent
                                    text: modelData.label
                                    color: selected ? Theme.textPrimary : Theme.textSecondary
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.fontSm
                                    font.weight: selected ? Font.Medium : Font.Normal
                                }

                                MouseArea {
                                    id: tabMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        drawer.activeTab = modelData.id
                                        libraryScroll.contentY = 0
                                    }
                                }
                            }
                        }
                    }
                }

                // Right cluster: floating glass pill Search + Done/Close
                Row {
                    anchors.right: parent.right
                    anchors.rightMargin: drawer.sidePadding
                    anchors.top: drawer.isLandscape ? undefined : parent.top
                    anchors.topMargin: drawer.isLandscape ? 0 : 20
                    anchors.verticalCenter: drawer.isLandscape ? parent.verticalCenter : undefined
                    spacing: 10

                    Rectangle {
                        width: drawer.isLandscape ? Math.min(310, Math.max(200, drawerCard.width * 0.24)) : Math.min(260, Math.max(170, drawerCard.width * 0.44))
                        height: Theme.touchMode ? 42 : 36
                        radius: height / 2
                        color: Theme.isLight ? Theme.bgSurfaceElevated : Theme.bgCard
                        border.width: searchInput.activeFocus ? 1.5 : 1
                        border.color: searchInput.activeFocus ? Theme.primary : Theme.borderSubtle

                        TextInput {
                            id: searchInput
                            anchors.left: parent.left
                            anchors.right: searchTrailing.left
                            anchors.leftMargin: 18
                            anchors.rightMargin: 8
                            anchors.verticalCenter: parent.verticalCenter
                            color: Theme.textPrimary
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontMd
                            clip: true
                            text: drawer.searchQuery
                            onTextChanged: drawer.searchQuery = text

                            Keys.onEscapePressed: {
                                if (drawer.pinHintMode) {
                                    drawer.pinHintMode = false
                                    drawer.searchQuery = ""
                                } else if (drawer.searchQuery.length > 0) {
                                    drawer.searchQuery = ""
                                } else {
                                    shellState.closeAllPopups()
                                }
                            }
                            Keys.onReturnPressed: {
                                const items = appIndex.filterApps(drawer.searchQuery, "All")
                                if (items.length > 0) {
                                    if (drawer.pinHintMode) {
                                        configService.togglePin(items[0].desktopId)
                                    } else {
                                        drawer.launchAndClose(items[0].desktopId)
                                    }
                                }
                            }

                            Text {
                                visible: parent.text.length === 0
                                text: "Search"
                                color: Theme.textMuted
                                font: parent.font
                            }
                        }

                        Item {
                            id: searchTrailing
                            anchors.right: parent.right
                            anchors.rightMargin: 12
                            anchors.verticalCenter: parent.verticalCenter
                            width: 24
                            height: 24

                            Text {
                                visible: drawer.searchQuery.length === 0
                                anchors.centerIn: parent
                                text: "⌕"
                                color: Theme.textMuted
                                font.pixelSize: 20
                            }

                            Text {
                                visible: drawer.searchQuery.length > 0
                                anchors.centerIn: parent
                                text: "×"
                                color: Theme.textSecondary
                                font.pixelSize: 20

                                MouseArea {
                                    anchors.fill: parent
                                    anchors.margins: -10
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: drawer.searchQuery = ""
                                }
                            }
                        }
                    }

                    ActionButton {
                        visible: drawer.pinHintMode
                        text: "Done"
                        active: true
                        implicitHeight: Theme.touchMode ? 44 : 38
                        horizontalPadding: 16
                        onClicked: {
                            drawer.pinHintMode = false
                            drawer.searchQuery = ""
                        }
                    }

                    Rectangle {
                        visible: !drawer.pinHintMode
                        width: Theme.touchMode ? 42 : 36
                        height: width
                        radius: width / 2
                        color: closeMouse.containsMouse ? Theme.bgSurfaceHover : Theme.bgControl
                        border.width: 0

                        Text {
                            anchors.centerIn: parent
                            text: "×"
                            color: Theme.textSecondary
                            font.pixelSize: 22
                            font.weight: Font.Light
                        }

                        MouseArea {
                            id: closeMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: shellState.closeAllPopups()
                        }
                    }
                }
            }

            // =================================================================
            // Scrollable Spatial Programs Library Body
            // =================================================================
            Item {
                width: parent.width
                height: Math.max(200, parent.height - headerBar.height - footerBar.height)

                Flickable {
                    id: libraryScroll
                    anchors.fill: parent
                    contentWidth: width
                    contentHeight: libraryCol.implicitHeight + 36
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds

                    // Minimal floating pill scrollbar on right edge
                    ScrollBar.vertical: ScrollBar {
                        policy: ScrollBar.AsNeeded
                        width: 10
                        padding: 2
                        contentItem: Rectangle {
                            implicitWidth: 6
                            radius: 3
                            color: Theme.isLight ? Theme.borderStrong : Theme.textMuted
                            opacity: parent.active ? 0.85 : 0.42
                            Behavior on opacity { NumberAnimation { duration: Theme.animFast } }
                        }
                        background: Item {}
                    }

                    Column {
                        id: libraryCol
                        x: drawer.sidePadding
                        width: drawer.contentWidth
                        spacing: 26

                        // ---------------------------------------------------------
                        // MODE A: Instant Search / Add-to-Favorites Grid
                        // ---------------------------------------------------------
                        Column {
                            id: searchSection
                            visible: drawer.searchQuery.length > 0 || drawer.pinHintMode
                            width: parent.width
                            spacing: 18

                            readonly property var results: appIndex.filterApps(drawer.searchQuery, "All")

                            Row {
                                width: parent.width
                                spacing: 10

                                Text {
                                    text: drawer.pinHintMode
                                        ? "Tap any app to add or remove from Favorites"
                                        : (drawer.searchQuery.length > 0 ? "Results" : "All Applications")
                                    color: Theme.textPrimary
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.fontLg
                                    font.weight: Font.Medium
                                    anchors.verticalCenter: parent.verticalCenter
                                }

                                Text {
                                    text: "(" + searchSection.results.length + ")"
                                    color: Theme.textMuted
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.fontSm
                                    anchors.verticalCenter: parent.verticalCenter
                                }
                            }

                            Grid {
                                visible: searchSection.results.length > 0
                                width: parent.width
                                columns: drawer.gridCols
                                rowSpacing: 16
                                columnSpacing: 0

                                Repeater {
                                    model: searchSection.results
                                    delegate: ProgramIconTile {
                                        id: searchTile
                                        required property var modelData
                                        width: drawer.cellWidth
                                        iconSize: drawer.iconSize
                                        appData: modelData
                                        pinned: configService.isPinned(modelData.desktopId)
                                        pinHintMode: drawer.pinHintMode
                                        onLaunched: (id) => drawer.launchAndClose(id)
                                        onPinToggled: (id) => configService.togglePin(id)
                                        onContextRequested: (app, lx, ly) => drawer.openAppContextMenu(app, false, searchTile, lx, ly)
                                    }
                                }
                            }

                            Column {
                                visible: searchSection.results.length === 0
                                width: parent.width
                                spacing: 12
                                topPadding: 36
                                bottomPadding: 36

                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: "No applications matching \"" + drawer.searchQuery + "\""
                                    color: Theme.textSecondary
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.fontMd
                                }

                                ActionButton {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: "Clear search"
                                    implicitHeight: Theme.controlHeight
                                    horizontalPadding: 18
                                    onClicked: drawer.searchQuery = ""
                                }
                            }
                        }

                        // ---------------------------------------------------------
                        // MODE B: Spatial Library / Favorites / Recent
                        // ---------------------------------------------------------
                        Column {
                            visible: drawer.searchQuery.length === 0 && !drawer.pinHintMode
                            width: parent.width
                            spacing: 28

                            // ---- Recently Used: Floating Artwork Showcase Cards ----
                            Column {
                                visible: drawer.activeTab === "library" || drawer.activeTab === "recent"
                                width: parent.width
                                spacing: 16

                                Text {
                                    text: "Recently used"
                                    color: Theme.textPrimary
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.fontLg
                                    font.weight: Font.Medium
                                }

                                // Quiet flat hint note on first boot (no fake data)
                                Text {
                                    visible: appIndex.recentApps.length === 0
                                    text: "Applications you open will appear here for quick access."
                                    color: Theme.textMuted
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.fontSm
                                }

                                // Flat horizontal Recently used card strip (inspired directly by Dribbble reference)
                                Flickable {
                                    visible: appIndex.recentApps.length > 0 && !(drawer.recentExpanded || drawer.activeTab === "recent")
                                    width: parent.width
                                    height: drawer.recentCardHeight + 4
                                    contentWidth: recentStripRow.implicitWidth + 4
                                    clip: true
                                    boundsBehavior: Flickable.StopAtBounds

                                    Row {
                                        id: recentStripRow
                                        spacing: 16

                                        Repeater {
                                            model: appIndex.recentApps.slice(0, Math.min(8, appIndex.recentApps.length))
                                            delegate: Rectangle {
                                                id: recCard
                                                required property var modelData
                                                width: drawer.recentCardWidth
                                                height: drawer.recentCardHeight
                                                radius: Theme.radiusLg
                                                color: recMouse.containsMouse
                                                    ? Theme.bgSurfaceHover
                                                    : (Theme.isLight ? Theme.bgSurfaceElevated : Theme.bgCard)
                                                border.width: 1
                                                border.color: Theme.borderSubtle
                                                scale: recMouse.pressed ? Theme.pressScale : 1.0

                                                Behavior on scale {
                                                    NumberAnimation { duration: Theme.animInstant; easing.type: Theme.easeOut }
                                                }
                                                Behavior on color { ColorAnimation { duration: Theme.animFast } }

                                                // Subtle pinned indicator dot top-right
                                                Rectangle {
                                                    visible: configService.isPinned(recCard.modelData.desktopId)
                                                    anchors.top: parent.top
                                                    anchors.right: parent.right
                                                    anchors.topMargin: 16
                                                    anchors.rightMargin: 16
                                                    width: 7
                                                    height: 7
                                                    radius: 4
                                                    color: Theme.primary
                                                }

                                                // Flat original app icon top-left (no box, no shadow, no tint)
                                                AppIcon {
                                                    anchors.top: parent.top
                                                    anchors.left: parent.left
                                                    anchors.topMargin: 18
                                                    anchors.leftMargin: 18
                                                    iconName: recCard.modelData.icon || "application-x-executable"
                                                    size: 34
                                                }

                                                // Clean typographic metadata bottom-left
                                                Column {
                                                    anchors.left: parent.left
                                                    anchors.right: parent.right
                                                    anchors.bottom: parent.bottom
                                                    anchors.margins: 18
                                                    spacing: 4

                                                    Text {
                                                        width: parent.width
                                                        text: (recCard.modelData.lastLaunchedText || "Recent")
                                                            + "  ·  " + (recCard.modelData.category || "")
                                                        color: Theme.textMuted
                                                        font.family: Theme.fontFamily
                                                        font.pixelSize: Theme.fontXs
                                                        elide: Text.ElideRight
                                                    }

                                                    Text {
                                                        width: parent.width
                                                        text: recCard.modelData.name || ""
                                                        color: Theme.textPrimary
                                                        font.family: Theme.fontFamily
                                                        font.pixelSize: Theme.fontMd
                                                        font.weight: Font.Medium
                                                        elide: Text.ElideRight
                                                        maximumLineCount: 2
                                                        wrapMode: Text.Wrap
                                                    }
                                                }

                                                MouseArea {
                                                    id: recMouse
                                                    anchors.fill: parent
                                                    hoverEnabled: true
                                                    pressAndHoldInterval: 480
                                                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                                                    cursorShape: Qt.PointingHandCursor
                                                    onPressAndHold: (mouse) => drawer.openAppContextMenu(recCard.modelData, true, recMouse, mouse.x, mouse.y)
                                                    onClicked: (mouse) => {
                                                        if (mouse.button === Qt.RightButton) {
                                                            drawer.openAppContextMenu(recCard.modelData, true, recMouse, mouse.x, mouse.y)
                                                        } else {
                                                            drawer.launchAndClose(recCard.modelData.desktopId)
                                                        }
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }

                                // Expanded flat card grid ("Show more" or Recent tab)
                                Flow {
                                    visible: appIndex.recentApps.length > 0 && (drawer.recentExpanded || drawer.activeTab === "recent")
                                    width: parent.width
                                    spacing: 16

                                    Repeater {
                                        model: appIndex.recentApps
                                        delegate: Rectangle {
                                            id: recGridCard
                                            required property var modelData
                                            width: drawer.recentCardWidth
                                            height: drawer.recentCardHeight
                                            radius: Theme.radiusLg
                                            color: recGMouse.containsMouse
                                                ? Theme.bgSurfaceHover
                                                : (Theme.isLight ? Theme.bgSurfaceElevated : Theme.bgCard)
                                            border.width: 1
                                            border.color: Theme.borderSubtle
                                            scale: recGMouse.pressed ? Theme.pressScale : 1.0

                                            Behavior on scale { NumberAnimation { duration: Theme.animInstant } }
                                            Behavior on color { ColorAnimation { duration: Theme.animFast } }

                                            Rectangle {
                                                visible: configService.isPinned(recGridCard.modelData.desktopId)
                                                anchors.top: parent.top
                                                anchors.right: parent.right
                                                anchors.topMargin: 16
                                                anchors.rightMargin: 16
                                                width: 7
                                                height: 7
                                                radius: 4
                                                color: Theme.primary
                                            }

                                            AppIcon {
                                                anchors.top: parent.top
                                                anchors.left: parent.left
                                                anchors.topMargin: 18
                                                anchors.leftMargin: 18
                                                iconName: recGridCard.modelData.icon || "application-x-executable"
                                                size: 34
                                            }

                                            Column {
                                                anchors.left: parent.left
                                                anchors.right: parent.right
                                                anchors.bottom: parent.bottom
                                                anchors.margins: 18
                                                spacing: 4

                                                Text {
                                                    width: parent.width
                                                    text: (recGridCard.modelData.lastLaunchedText || "Recent")
                                                        + "  ·  " + (recGridCard.modelData.category || "")
                                                    color: Theme.textMuted
                                                    font.family: Theme.fontFamily
                                                    font.pixelSize: Theme.fontXs
                                                    elide: Text.ElideRight
                                                }

                                                Text {
                                                    width: parent.width
                                                    text: recGridCard.modelData.name || ""
                                                    color: Theme.textPrimary
                                                    font.family: Theme.fontFamily
                                                    font.pixelSize: Theme.fontMd
                                                    font.weight: Font.Medium
                                                    elide: Text.ElideRight
                                                    maximumLineCount: 2
                                                    wrapMode: Text.Wrap
                                                }
                                            }

                                            MouseArea {
                                                id: recGMouse
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                pressAndHoldInterval: 480
                                                acceptedButtons: Qt.LeftButton | Qt.RightButton
                                                cursorShape: Qt.PointingHandCursor
                                                onPressAndHold: (mouse) => drawer.openAppContextMenu(recGridCard.modelData, true, recGMouse, mouse.x, mouse.y)
                                                onClicked: (mouse) => {
                                                    if (mouse.button === Qt.RightButton) {
                                                        drawer.openAppContextMenu(recGridCard.modelData, true, recGMouse, mouse.x, mouse.y)
                                                    } else {
                                                        drawer.launchAndClose(recGridCard.modelData.desktopId)
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }

                                // Clean flat outline "Show more" pill + subtle Clear
                                Row {
                                    visible: appIndex.recentApps.length > 0
                                    spacing: 14

                                    Rectangle {
                                        visible: drawer.activeTab === "library" && appIndex.recentApps.length > drawer.recentPreviewCount
                                        width: showMoreLabel.implicitWidth + 32
                                        height: 36
                                        radius: height / 2
                                        color: showMoreMouse.containsMouse ? Theme.bgControl : "transparent"
                                        border.width: 1
                                        border.color: Theme.borderStrong

                                        Text {
                                            id: showMoreLabel
                                            anchors.centerIn: parent
                                            text: drawer.recentExpanded ? "Show less" : "Show more"
                                            color: Theme.textPrimary
                                            font.family: Theme.fontFamily
                                            font.pixelSize: Theme.fontXs
                                            font.weight: Font.Medium
                                        }

                                        MouseArea {
                                            id: showMoreMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: drawer.recentExpanded = !drawer.recentExpanded
                                        }
                                    }

                                    Text {
                                        text: "Clear history"
                                        color: clearMouse.containsMouse ? Theme.textPrimary : Theme.textMuted
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontXs
                                        anchors.verticalCenter: parent.verticalCenter

                                        MouseArea {
                                            id: clearMouse
                                            anchors.fill: parent
                                            anchors.margins: -8
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: {
                                                drawer.recentExpanded = false
                                                appIndex.clearRecentApps()
                                            }
                                        }
                                    }
                                }
                            }

                            // ---- Hairline Divider ----
                            Rectangle {
                                visible: drawer.activeTab === "library"
                                width: parent.width
                                height: 1
                                color: Theme.borderSubtle
                            }

                            // ---- Favorites Section (Collapsible + floating glass "+" tile) ----
                            Column {
                                visible: drawer.activeTab === "library" || drawer.activeTab === "favorites"
                                width: parent.width
                                spacing: 14

                                Item {
                                    width: parent.width
                                    height: 34

                                    Row {
                                        anchors.left: parent.left
                                        anchors.verticalCenter: parent.verticalCenter
                                        spacing: 12

                                        Text {
                                            visible: drawer.activeTab === "library"
                                            text: "⌄"
                                            color: Theme.textSecondary
                                            font.pixelSize: 18
                                            anchors.verticalCenter: parent.verticalCenter
                                            anchors.verticalCenterOffset: drawer.isSectionCollapsed("favorites") ? 0 : -3
                                            rotation: drawer.isSectionCollapsed("favorites") ? -90 : 0
                                            Behavior on rotation { NumberAnimation { duration: Theme.animFast; easing.type: Theme.easeOut } }
                                        }

                                        Text {
                                            text: "Favorites"
                                            color: Theme.textPrimary
                                            font.family: Theme.fontFamily
                                            font.pixelSize: Theme.fontLg
                                            font.weight: Font.Medium
                                            anchors.verticalCenter: parent.verticalCenter
                                        }
                                    }

                                    MouseArea {
                                        anchors.fill: parent
                                        enabled: drawer.activeTab === "library"
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: drawer.toggleSection("favorites")
                                    }
                                }

                                Flow {
                                    visible: drawer.activeTab === "favorites" || !drawer.isSectionCollapsed("favorites")
                                    width: parent.width
                                    spacing: 0

                                    Repeater {
                                        model: appIndex.pinnedAppEntries(configService.pinnedApps)
                                        delegate: ProgramIconTile {
                                            id: favTile
                                            required property var modelData
                                            width: drawer.cellWidth
                                            iconSize: drawer.iconSize
                                            appData: modelData
                                            pinned: true
                                            showPinBadge: false
                                            onLaunched: (id) => drawer.launchAndClose(id)
                                            onPinToggled: (id) => configService.togglePin(id)
                                            onContextRequested: (app, lx, ly) => drawer.openAppContextMenu(app, false, favTile, lx, ly)
                                        }
                                    }

                                    // Flat minimal "+" quick-pin tile aligned directly with icon rows
                                    Item {
                                        width: drawer.cellWidth
                                        height: Theme.touchMode ? 124 : 112

                                        Rectangle {
                                            anchors.horizontalCenter: parent.horizontalCenter
                                            y: Theme.touchMode ? 18 : 15
                                            width: drawer.iconSize
                                            height: drawer.iconSize
                                            radius: Theme.radiusMd
                                            color: addFavMouse.containsMouse ? Theme.bgSurfaceHover : Theme.bgControl
                                            border.width: 1
                                            border.color: Theme.borderSubtle
                                            scale: addFavMouse.pressed ? Theme.pressScale : 1.0
                                            Behavior on scale { NumberAnimation { duration: Theme.animInstant } }
                                            Behavior on color { ColorAnimation { duration: Theme.animFast } }

                                            Text {
                                                anchors.centerIn: parent
                                                text: "+"
                                                color: Theme.textSecondary
                                                font.pixelSize: 26
                                                font.weight: Font.Light
                                            }

                                            MouseArea {
                                                id: addFavMouse
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: {
                                                    drawer.pinHintMode = true
                                                    searchInput.forceActiveFocus()
                                                }
                                            }
                                        }
                                    }
                                }
                            }

                            // ---- Organized Collapsible Category Sections (Library tab) ----
                            Repeater {
                                model: drawer.activeTab === "library" ? appIndex.groupedApps("") : []
                                delegate: Column {
                                    id: catSection
                                    required property var modelData
                                    readonly property string catName: modelData.category || "Other"
                                    readonly property var catApps: modelData.apps || []
                                    readonly property bool collapsed: drawer.isSectionCollapsed("cat:" + catName)
                                    readonly property bool expanded: drawer.isCategoryExpanded(catName)
                                    readonly property bool hasMore: catApps.length > drawer.gridCols
                                    readonly property var shownApps: expanded ? catApps : catApps.slice(0, drawer.gridCols)

                                    width: parent.width
                                    spacing: 14

                                    Rectangle {
                                        width: parent.width
                                        height: 1
                                        color: Theme.borderSubtle
                                    }

                                    Item {
                                        width: parent.width
                                        height: 36

                                        Row {
                                            anchors.left: parent.left
                                            anchors.verticalCenter: parent.verticalCenter
                                            spacing: 12

                                            Text {
                                                text: "⌄"
                                                color: Theme.textSecondary
                                                font.pixelSize: 18
                                                anchors.verticalCenter: parent.verticalCenter
                                                anchors.verticalCenterOffset: catSection.collapsed ? 0 : -3
                                                rotation: catSection.collapsed ? -90 : 0
                                                Behavior on rotation { NumberAnimation { duration: Theme.animFast; easing.type: Theme.easeOut } }
                                            }

                                            Text {
                                                text: catSection.catName
                                                color: Theme.textPrimary
                                                font.family: Theme.fontFamily
                                                font.pixelSize: Theme.fontLg
                                                font.weight: Font.Medium
                                                anchors.verticalCenter: parent.verticalCenter
                                            }

                                            Text {
                                                text: catSection.catApps.length
                                                color: Theme.textMuted
                                                font.family: Theme.fontFamily
                                                font.pixelSize: Theme.fontXs
                                                anchors.verticalCenter: parent.verticalCenter
                                            }
                                        }

                                        MouseArea {
                                            anchors.left: parent.left
                                            anchors.right: moreBtn.visible ? moreBtn.left : parent.right
                                            anchors.top: parent.top
                                            anchors.bottom: parent.bottom
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: drawer.toggleSection("cat:" + catSection.catName)
                                        }

                                        Row {
                                            id: moreBtn
                                            visible: catSection.hasMore && !catSection.collapsed
                                            anchors.right: parent.right
                                            anchors.verticalCenter: parent.verticalCenter
                                            spacing: 6

                                            Text {
                                                text: catSection.expanded ? "Less" : "More"
                                                color: moreMouse.containsMouse ? Theme.textPrimary : Theme.textSecondary
                                                font.family: Theme.fontFamily
                                                font.pixelSize: Theme.fontSm
                                                anchors.verticalCenter: parent.verticalCenter
                                            }

                                            Text {
                                                text: "⌄"
                                                color: moreMouse.containsMouse ? Theme.textPrimary : Theme.textSecondary
                                                font.pixelSize: 16
                                                rotation: catSection.expanded ? 180 : 0
                                                anchors.verticalCenter: parent.verticalCenter
                                                anchors.verticalCenterOffset: catSection.expanded ? 3 : -3
                                                Behavior on rotation { NumberAnimation { duration: Theme.animFast } }
                                            }

                                            MouseArea {
                                                id: moreMouse
                                                anchors.fill: parent
                                                anchors.margins: -8
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: drawer.toggleCategoryExpanded(catSection.catName)
                                            }
                                        }
                                    }

                                    Grid {
                                        visible: !catSection.collapsed
                                        width: parent.width
                                        columns: drawer.gridCols
                                        rowSpacing: 14
                                        columnSpacing: 0

                                        Repeater {
                                            model: catSection.shownApps
                                            delegate: ProgramIconTile {
                                                id: catTile
                                                required property var modelData
                                                width: drawer.cellWidth
                                                iconSize: drawer.iconSize
                                                appData: modelData
                                                pinned: configService.isPinned(modelData.desktopId)
                                                onLaunched: (id) => drawer.launchAndClose(id)
                                                onPinToggled: (id) => configService.togglePin(id)
                                                onContextRequested: (app, lx, ly) => drawer.openAppContextMenu(app, false, catTile, lx, ly)
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // =================================================================
            // Minimal Glass Footer Utility Strip (Settings, LXQt, Lock & Power)
            // =================================================================
            Item {
                id: footerBar
                width: parent.width
                height: Theme.touchMode ? 64 : 54

                Rectangle {
                    anchors.top: parent.top
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.leftMargin: drawer.sidePadding
                    anchors.rightMargin: drawer.sidePadding
                    height: 1
                    color: Theme.borderSubtle
                }

                Row {
                    visible: drawer.confirmPowerAction.length === 0
                    anchors.left: parent.left
                    anchors.leftMargin: drawer.sidePadding - 8
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 6

                    ActionButton {
                        iconName: "preferences-desktop-theme"
                        text: "Krane Settings"
                        horizontalPadding: 12
                        onClicked: shellState.openSettings("appearance")
                    }

                    ActionButton {
                        iconName: "preferences-system"
                        text: "LXQt"
                        horizontalPadding: 12
                        onClicked: {
                            appIndex.launchCommand("lxqt-config")
                            shellState.closeAllPopups()
                        }
                    }
                }

                Row {
                    visible: drawer.confirmPowerAction.length === 0
                    anchors.right: parent.right
                    anchors.rightMargin: drawer.sidePadding - 6
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 4

                    ActionButton {
                        iconName: "system-lock-screen"
                        horizontalPadding: 10
                        onClicked: {
                            shellState.closeAllPopups()
                            powerService.lockScreen()
                        }
                    }
                    ActionButton {
                        iconName: "system-log-out"
                        horizontalPadding: 10
                        onClicked: drawer.confirmPowerAction = "logout"
                    }
                    ActionButton {
                        iconName: "system-suspend"
                        horizontalPadding: 10
                        onClicked: drawer.confirmPowerAction = "suspend"
                    }
                    ActionButton {
                        iconName: "system-reboot"
                        horizontalPadding: 10
                        onClicked: drawer.confirmPowerAction = "reboot"
                    }
                    ActionButton {
                        iconName: "system-shutdown"
                        danger: true
                        horizontalPadding: 10
                        onClicked: drawer.confirmPowerAction = "poweroff"
                    }
                }

                Row {
                    visible: drawer.confirmPowerAction.length > 0
                    anchors.right: parent.right
                    anchors.rightMargin: drawer.sidePadding
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 12

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Confirm " + drawer.confirmPowerAction + "?"
                        color: Theme.textPrimary
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontMd
                        font.weight: Font.Medium
                    }

                    ActionButton {
                        text: "Cancel"
                        anchors.verticalCenter: parent.verticalCenter
                        onClicked: drawer.confirmPowerAction = ""
                    }

                    ActionButton {
                        text: "Yes"
                        danger: drawer.confirmPowerAction === "poweroff" || drawer.confirmPowerAction === "reboot"
                        active: true
                        anchors.verticalCenter: parent.verticalCenter
                        onClicked: {
                            const act = drawer.confirmPowerAction
                            drawer.confirmPowerAction = ""
                            shellState.closeAllPopups()
                            if (act === "logout") powerService.logOut()
                            else if (act === "suspend") powerService.suspend()
                            else if (act === "reboot") powerService.reboot()
                            else if (act === "poweroff") powerService.powerOff()
                        }
                    }
                }
            }
        }

        // Long-press / Right-click Contextual Actions Menu (reusing shared ContextMenu)
        ContextMenu {
            id: appMenu
            items: {
                if (!drawer.menuApp || !drawer.menuApp.desktopId) return []
                const id = drawer.menuApp.desktopId
                const pinned = configService.isPinned(id)
                const list = [
                    { id: "open", label: "Open " + (drawer.menuApp.name || ""), icon: "system-run" },
                    { id: "pin", label: pinned ? "Remove from Favorites" : "Add to Favorites", icon: pinned ? "non-starred" : "starred" }
                ]
                if (drawer.menuFromRecent) {
                    list.push({ id: "remove-recent", label: "Remove from Recent", icon: "edit-clear" })
                }
                list.push({ separator: true })
                list.push({ id: "copy-id", label: "Copy App ID", icon: "edit-copy" })
                return list
            }
            onItemTriggered: (actionId) => {
                if (!drawer.menuApp || !drawer.menuApp.desktopId) return
                const id = drawer.menuApp.desktopId
                if (actionId === "open") {
                    drawer.launchAndClose(id)
                } else if (actionId === "pin") {
                    configService.togglePin(id)
                } else if (actionId === "remove-recent") {
                    appIndex.removeRecentApp(id)
                } else if (actionId === "copy-id") {
                    appIndex.copyToClipboard(id)
                }
            }
        }
    }
}
