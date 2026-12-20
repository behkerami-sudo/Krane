import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Window
import KraneNext

Window {
    id: settingsWin
    width: 980
    height: 720
    property bool isOpen: shellState.settingsOpen
    property bool closing: false
    property bool isMaximized: false
    property string activeSection: normalizeSection(shellState.settingsSection)
    property string searchQuery: ""
    property var detectedThemes: []
    property var detectedFonts: []
    property var savedGeom: ({ x: 0, y: 0, w: 980, h: 720 })

    readonly property bool compactLayout: width < 720
    readonly property var accentPalette: [
        "#D32F2F", "#18191E", "#2563EB", "#15803D", "#B45309", "#64748B"
    ]
    readonly property var sections: [
        { id: "appearance", group: "Personalization", label: "Appearance", icon: "preferences-desktop-theme" },
        { id: "wallpaper", group: "Personalization", label: "Wallpaper", icon: "preferences-desktop-wallpaper" },
        { id: "icons", group: "Personalization", label: "Icons", icon: "preferences-desktop-icons" },
        { id: "typography", group: "Personalization", label: "Typography", icon: "preferences-desktop-font" },
        { id: "panel", group: "Desktop & Windows", label: "Panel & Taskbar", icon: "preferences-desktop-display" },
        { id: "windows", group: "Desktop & Windows", label: "Windows & Themes", icon: "preferences-system-windows" },
        { id: "widgets", group: "Desktop & Windows", label: "Widgets", icon: "preferences-desktop" },
        { id: "weather", group: "Desktop & Windows", label: "Weather", icon: "weather-few-clouds" },
        { id: "performance", group: "System", label: "Performance", icon: "preferences-desktop-effects" },
        { id: "update", group: "System", label: "System Update", icon: "system-software-update" },
        { id: "about", group: "System", label: "About Krane Next", icon: "help-about" }
    ]
    readonly property var searchIndex: [
        { section: "appearance", title: "Color Mode (Light / Dark)", subtitle: "Switch shell palette and contrast mode", keys: "theme dark light mode color appearance" },
        { section: "appearance", title: "Accent Color", subtitle: "Restrained crimson default and custom highlights", keys: "accent red color highlight primary" },
        { section: "appearance", title: "Touch-Optimized Sizing", subtitle: "44–48 px hit targets for 10.1\" tablet touch", keys: "touch sizing tablet density target" },
        { section: "appearance", title: "Sync External App Theme", subtitle: "Apply Krane Next look to Openbox, LXQt & PCManFM-Qt", keys: "openbox lxqt qt pcmanfm theme sync unified external qss" },
        { section: "wallpaper", title: "Desktop Background & Fit", subtitle: "Choose wallpaper, crop/fit/stretch, or slideshow", keys: "wallpaper background image slideshow crop fit stretch" },
        { section: "icons", title: "System Icon Theme", subtitle: "Choose installed icon theme for shell & apps", keys: "icon theme papirus breeze" },
        { section: "typography", title: "Font Family, Size & Scale", subtitle: "Adjust reading comfort for 1920×1200 display", keys: "font typography text size scale noto" },
        { section: "panel", title: "Taskbar Visibility & Auto-Hide", subtitle: "Always show, auto-hide, intelligent, or never", keys: "panel taskbar dock hide autohide always intelligent visibility" },
        { section: "panel", title: "Floating Dock, Alignment & Opacity", subtitle: "Centered icons, floating margins, height, icon size", keys: "dock floating center left alignment opacity height radius margin" },
        { section: "panel", title: "Panel Elements & Tray", subtitle: "Launcher, pinned apps, running labels, tray, clock", keys: "tray clock launcher pinned running labels indicator" },
        { section: "windows", title: "Window Title Bar & Touch Controls", subtitle: "Title bar height, control width, rounded top corners", keys: "window title bar close minimize maximize red hover corners" },
        { section: "windows", title: "Openbox & LXQt Theme Integration", subtitle: "Custom geometric window buttons & unified Qt stylesheet", keys: "openbox themerc xbm lxqt pcmanfm decoration external qss" },
        { section: "widgets", title: "Desktop Widgets Manager", subtitle: "Add, remove, enable, reorder, resize, or reset tiles", keys: "widget bento clock calendar battery sysmon media quick drag" },
        { section: "weather", title: "Weather City, Units & SVG Icons", subtitle: "Open-Meteo forecast, Celsius/Fahrenheit, 10 conditions", keys: "weather forecast city temperature celsius fahrenheit svg" },
        { section: "performance", title: "Animations & Reduced Motion", subtitle: "Tune speed, intensity, and ambient widget motion", keys: "animation motion speed intensity reduce smooth ambient" },
        { section: "performance", title: "Live Diagnostics (RAM / FPS / CPU)", subtitle: "Inspect MT8183 shell memory, render loop, and FPS", keys: "fps ram memory cpu temp diagnostics performance mt8183" },
        { section: "performance", title: "Screen Rotation & 24-Hour Clock", subtitle: "Auto-rotate display and clock time format", keys: "rotate rotation orientation 24h clock" },
        { section: "update", title: "Built-in GitHub Updater", subtitle: "Check releases, build ARM64, validate, install & rollback", keys: "update github release commit rollback backup version install" },
        { section: "about", title: "System & Hardware Information", subtitle: "Krane Next v0.2.0 · Lenovo Chromebook Duet · Plasma safety", keys: "about version hardware duet krane plasma config" }
    ]
    readonly property var searchMatches: {
        const q = searchQuery.trim().toLowerCase()
        if (q.length === 0) return []
        return searchIndex.filter(item =>
            item.title.toLowerCase().indexOf(q) >= 0 ||
            item.subtitle.toLowerCase().indexOf(q) >= 0 ||
            item.keys.indexOf(q) >= 0 ||
            item.section.indexOf(q) >= 0
        )
    }
    readonly property var weatherPreviewItems: [
        { cond: "clear", label: "Clear" },
        { cond: "few-clouds", label: "Few Clouds" },
        { cond: "scattered-clouds", label: "Scattered" },
        { cond: "broken-clouds", label: "Broken" },
        { cond: "overcast", label: "Overcast" },
        { cond: "drizzle", label: "Drizzle" },
        { cond: "rain", label: "Rain" },
        { cond: "thunderstorm", label: "Storm" },
        { cond: "snow", label: "Snow" },
        { cond: "fog", label: "Mist / Fog" }
    ]

    visible: false
    color: "transparent"
    flags: Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint | Qt.Tool
    title: "Krane Settings"

    function normalizeSection(sec) {
        if (!sec) return "appearance"
        if (sec === "animations" || sec === "display") return "performance"
        return sec
    }

    function refreshDiscoveryLists() {
        detectedThemes = ["Auto (Best Installed)"].concat(configService.availableIconThemes())
        detectedFonts = configService.availableFontFamilies()
    }

    function widgetEntryForType(widgetType) {
        const list = configService.widgetList
        for (let i = 0; i < list.length; ++i) {
            if (list[i].type === widgetType) return list[i]
        }
        return null
    }

    function countInstancesOfType(widgetType) {
        return widgetEntryForType(widgetType) ? 1 : 0
    }

    function widgetMeta(widgetType) {
        const cat = configService.widgetCatalog()
        for (let i = 0; i < cat.length; ++i) {
            if (cat[i].type === widgetType) return cat[i]
        }
        return { type: widgetType, name: widgetType, description: "", icon: "preferences-desktop" }
    }

    function openWindow() {
        closeTimer.stop()
        closing = false
        refreshDiscoveryLists()
        activeSection = normalizeSection(shellState.settingsSection)
        visible = true
        windowManager.configureOverlayWindow(settingsWin, true, false, "dialog")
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
        const scr = settingsWin.screen || (Qt.application.screens.length > 0 ? Qt.application.screens[0] : null)
        if (!scr) return
        if (!isMaximized) {
            savedGeom = { x: settingsWin.x, y: settingsWin.y, w: settingsWin.width, h: settingsWin.height }
            settingsWin.x = scr.virtualX
            settingsWin.y = scr.virtualY
            settingsWin.width = scr.width
            settingsWin.height = scr.height
            isMaximized = true
        } else {
            settingsWin.x = savedGeom.x
            settingsWin.y = savedGeom.y
            settingsWin.width = savedGeom.w
            settingsWin.height = savedGeom.h
            isMaximized = false
        }
    }

    onIsOpenChanged: {
        if (isOpen) openWindow()
        else closeWindow()
    }

    onActiveSectionChanged: {
        pageScroll.contentY = 0
        if (Theme.motionActive && visible) {
            pageFade.restart()
        }
    }

    Connections {
        target: shellState
        function onSettingsSectionChanged() {
            const norm = settingsWin.normalizeSection(shellState.settingsSection)
            if (settingsWin.activeSection !== norm) {
                settingsWin.activeSection = norm
            }
        }
    }

    Timer {
        id: closeTimer
        repeat: false
        onTriggered: {
            settingsWin.closing = false
            settingsWin.visible = false
        }
    }

    ParallelAnimation {
        id: pageFade
        NumberAnimation {
            target: pageScroll
            property: "opacity"
            from: 0.55
            to: 1.0
            duration: Theme.animFast
            easing.type: Theme.easeOut
        }
        NumberAnimation {
            target: pageSlide
            property: "y"
            from: 10
            to: 0
            duration: Theme.animPage
            easing.type: Theme.easeOut
        }
    }

    GlassCard {
        id: card
        anchors.fill: parent
        radius: (configService.windowRoundedCorners && !settingsWin.isMaximized) ? Theme.radiusXl : 0
        opacity: 0.0
        scale: Theme.popupStartScale
        transformOrigin: Item.Center
        clip: true

        Behavior on opacity { NumberAnimation { duration: Theme.animNormal; easing.type: Theme.easeOut } }
        Behavior on scale { NumberAnimation { duration: Theme.animNormal; easing.type: Theme.easeOut } }

        Column {
            anchors.fill: parent

            // Unified Krane Next touch-friendly title bar
            WindowTitleBar {
                id: titleBar
                width: parent.width
                targetWindow: settingsWin
                title: "Krane Settings"
                subtitle: "System preferences & unified OS theme"
                iconName: "preferences-desktop-theme"
                active: true
                maximized: settingsWin.isMaximized
                onMinimizeClicked: shellState.closeAllPopups()
                onMaximizeClicked: settingsWin.toggleMaximize()
                onCloseClicked: shellState.closeAllPopups()
                onDragMoved: (targetX, targetY) => {
                    settingsWin.x = targetX
                    settingsWin.y = targetY
                }

                ActionButton {
                    iconName: "system-software-update"
                    text: settingsWin.compactLayout ? "" : "Updates"
                    horizontalPadding: 10
                    implicitHeight: 34
                    onClicked: {
                        settingsWin.searchQuery = ""
                        settingsWin.activeSection = "update"
                    }
                }

                ActionButton {
                    iconName: "preferences-system"
                    text: settingsWin.compactLayout ? "" : "LXQt"
                    horizontalPadding: 10
                    implicitHeight: 34
                    onClicked: appIndex.launchCommand("lxqt-config")
                }
            }

            // Compact search + horizontal tabs for portrait / narrow screens
            Column {
                visible: settingsWin.compactLayout
                width: parent.width
                spacing: 6
                padding: 8

                Rectangle {
                    width: parent.width - 16
                    x: 8
                    height: 40
                    radius: Theme.radiusMd
                    color: Theme.bgCard
                    border.width: 1
                    border.color: compactSearch.activeFocus ? Theme.primary : Theme.borderSubtle

                    Row {
                        anchors.fill: parent
                        anchors.leftMargin: 12
                        anchors.rightMargin: 10
                        spacing: 8

                        Text { text: "⌕"; color: Theme.textMuted; font.pixelSize: 17; anchors.verticalCenter: parent.verticalCenter }

                        TextInput {
                            id: compactSearch
                            width: parent.width - 46
                            anchors.verticalCenter: parent.verticalCenter
                            color: Theme.textPrimary
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSm
                            text: settingsWin.searchQuery
                            onTextChanged: settingsWin.searchQuery = text

                            Text {
                                visible: parent.text.length === 0
                                text: "Search settings..."
                                color: Theme.textMuted
                                font: parent.font
                            }
                        }

                        Text {
                            visible: settingsWin.searchQuery.length > 0
                            text: "×"
                            color: Theme.textSecondary
                            font.pixelSize: 18
                            anchors.verticalCenter: parent.verticalCenter
                            MouseArea {
                                anchors.fill: parent
                                anchors.margins: -8
                                onClicked: settingsWin.searchQuery = ""
                            }
                        }
                    }
                }

                Flickable {
                    width: parent.width
                    height: 46
                    contentWidth: compactNavRow.implicitWidth + 24
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds

                    Row {
                        id: compactNavRow
                        anchors.verticalCenter: parent.verticalCenter
                        x: 12
                        spacing: 6

                        Repeater {
                            model: settingsWin.sections
                            delegate: ActionButton {
                                required property var modelData
                                text: modelData.label
                                iconName: modelData.icon
                                iconSize: Theme.iconSm
                                active: settingsWin.searchQuery.length === 0 && settingsWin.activeSection === modelData.id
                                onClicked: {
                                    settingsWin.searchQuery = ""
                                    settingsWin.activeSection = modelData.id
                                }
                            }
                        }
                    }
                }
            }

            // Body: Left grouped sidebar + Right calm canvas content area
            Row {
                width: parent.width
                height: parent.height - titleBar.height - (settingsWin.compactLayout ? 108 : 0)

                // Sidebar navigation (landscape)
                Rectangle {
                    visible: !settingsWin.compactLayout
                    width: Theme.settingsSidebarWidth
                    height: parent.height
                    color: Theme.bgSidebar

                    Rectangle {
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.bottom: parent.bottom
                        width: 1
                        color: Theme.borderSubtle
                    }

                    Column {
                        anchors.fill: parent
                        anchors.margins: 12
                        spacing: 10

                        // Instant Settings Search pill
                        Rectangle {
                            width: parent.width
                            height: 42
                            radius: Theme.radiusMd
                            color: Theme.bgCard
                            border.width: sideSearch.activeFocus ? 1.5 : 1
                            border.color: sideSearch.activeFocus ? Theme.primary : Theme.borderSubtle

                            Row {
                                anchors.fill: parent
                                anchors.leftMargin: 12
                                anchors.rightMargin: 10
                                spacing: 8

                                Text {
                                    text: "⌕"
                                    color: sideSearch.activeFocus ? Theme.primary : Theme.textMuted
                                    font.pixelSize: 18
                                    anchors.verticalCenter: parent.verticalCenter
                                }

                                TextInput {
                                    id: sideSearch
                                    width: parent.width - 48
                                    anchors.verticalCenter: parent.verticalCenter
                                    color: Theme.textPrimary
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.fontSm
                                    clip: true
                                    text: settingsWin.searchQuery
                                    onTextChanged: settingsWin.searchQuery = text
                                    Keys.onEscapePressed: settingsWin.searchQuery = ""

                                    Text {
                                        visible: parent.text.length === 0
                                        text: "Search settings"
                                        color: Theme.textMuted
                                        font: parent.font
                                    }
                                }

                                Text {
                                    visible: settingsWin.searchQuery.length > 0
                                    text: "×"
                                    color: Theme.textSecondary
                                    font.pixelSize: 18
                                    anchors.verticalCenter: parent.verticalCenter

                                    MouseArea {
                                        anchors.fill: parent
                                        anchors.margins: -8
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: settingsWin.searchQuery = ""
                                    }
                                }
                            }
                        }

                        // Grouped category list
                        Flickable {
                            width: parent.width
                            height: parent.height - 52
                            contentHeight: navCol.implicitHeight + 8
                            clip: true
                            boundsBehavior: Flickable.StopAtBounds

                            Column {
                                id: navCol
                                width: parent.width
                                spacing: 3

                                Repeater {
                                    model: settingsWin.sections
                                    delegate: Column {
                                        id: navWrap
                                        required property var modelData
                                        required property int index
                                        readonly property bool showGroupHeader: index === 0 || settingsWin.sections[index - 1].group !== modelData.group
                                        readonly property bool selected: settingsWin.searchQuery.length === 0 && settingsWin.activeSection === modelData.id
                                        width: parent.width
                                        spacing: 2

                                        Text {
                                            visible: navWrap.showGroupHeader
                                            topPadding: navWrap.index === 0 ? 4 : 12
                                            bottomPadding: 4
                                            leftPadding: 10
                                            text: navWrap.modelData.group.toUpperCase()
                                            color: Theme.textMuted
                                            font.family: Theme.fontFamily
                                            font.pixelSize: 10
                                            font.weight: Font.Bold
                                            font.letterSpacing: 0.9
                                        }

                                        Rectangle {
                                            id: navItem
                                            width: parent.width
                                            height: 44
                                            radius: Theme.radiusMd
                                            color: navWrap.selected
                                                ? Theme.bgCard
                                                : (navMouse.containsMouse ? Theme.bgSurfaceHover : "transparent")
                                            border.width: navWrap.selected ? 1 : 0
                                            border.color: navWrap.selected ? Theme.borderSubtle : "transparent"
                                            scale: navMouse.pressed ? Theme.pressScale : 1.0

                                            Behavior on color { ColorAnimation { duration: Theme.animInstant } }
                                            Behavior on scale { NumberAnimation { duration: Theme.animInstant; easing.type: Theme.easeOut } }

                                            Rectangle {
                                                visible: navWrap.selected
                                                anchors.left: parent.left
                                                anchors.leftMargin: 5
                                                anchors.verticalCenter: parent.verticalCenter
                                                width: 3
                                                height: 20
                                                radius: 1.5
                                                color: Theme.primary
                                            }

                                            Row {
                                                anchors.fill: parent
                                                anchors.leftMargin: 14
                                                anchors.rightMargin: 10
                                                spacing: 10

                                                Rectangle {
                                                    width: 28
                                                    height: 28
                                                    radius: 8
                                                    anchors.verticalCenter: parent.verticalCenter
                                                    color: navWrap.selected ? Theme.primarySoft : Theme.bgControl

                                                    AppIcon {
                                                        iconName: navWrap.modelData.icon
                                                        size: 16
                                                        anchors.centerIn: parent
                                                    }
                                                }

                                                Text {
                                                    anchors.verticalCenter: parent.verticalCenter
                                                    width: parent.width - 42
                                                    text: navWrap.modelData.label
                                                    color: navWrap.selected ? Theme.textPrimary : Theme.textSecondary
                                                    font.family: Theme.fontFamily
                                                    font.pixelSize: Theme.fontSm
                                                    font.weight: navWrap.selected ? Font.DemiBold : Font.Medium
                                                    elide: Text.ElideRight
                                                }
                                            }

                                            MouseArea {
                                                id: navMouse
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: {
                                                    settingsWin.searchQuery = ""
                                                    settingsWin.activeSection = navWrap.modelData.id
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                // Right scrollable content canvas
                Rectangle {
                    width: parent.width - (settingsWin.compactLayout ? 0 : Theme.settingsSidebarWidth)
                    height: parent.height
                    color: Theme.bgWindowCanvas

                    Flickable {
                        id: pageScroll
                        anchors.fill: parent
                        contentHeight: pageCol.implicitHeight + Theme.spaceXl * 2
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds

                        transform: Translate { id: pageSlide; y: 0 }
                        ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

                        Column {
                            id: pageCol
                            width: pageScroll.width - Theme.spaceXl * 2
                            x: Theme.spaceXl
                            y: Theme.spaceXl
                            spacing: Theme.spaceMd

                            // =================================================
                            // 0. INSTANT SEARCH RESULTS
                            // =================================================
                            Column {
                                visible: settingsWin.searchQuery.trim().length > 0
                                width: parent.width
                                spacing: 12

                                Column {
                                    spacing: 2
                                    Text {
                                        text: "Search Results"
                                        color: Theme.textPrimary
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontXl
                                        font.weight: Font.Bold
                                    }
                                    Text {
                                        text: settingsWin.searchMatches.length + " matching preference" + (settingsWin.searchMatches.length === 1 ? "" : "s") + " for \"" + settingsWin.searchQuery + "\""
                                        color: Theme.textSecondary
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontSm
                                    }
                                }

                                Repeater {
                                    model: settingsWin.searchMatches
                                    delegate: Rectangle {
                                        required property var modelData
                                        width: parent.width
                                        height: 68
                                        radius: Theme.radiusLg
                                        color: resMouse.containsMouse ? Theme.bgSurfaceHover : Theme.bgCard
                                        border.width: 1
                                        border.color: Theme.borderSubtle
                                        scale: resMouse.pressed ? Theme.pressScale : 1.0

                                        Behavior on color { ColorAnimation { duration: Theme.animInstant } }
                                        Behavior on scale { NumberAnimation { duration: Theme.animInstant } }

                                        Row {
                                            anchors.fill: parent
                                            anchors.leftMargin: 16
                                            anchors.rightMargin: 16
                                            spacing: 12

                                            Column {
                                                width: parent.width - 120
                                                anchors.verticalCenter: parent.verticalCenter
                                                spacing: 2

                                                Text {
                                                    width: parent.width
                                                    text: modelData.title
                                                    color: Theme.textPrimary
                                                    font.family: Theme.fontFamily
                                                    font.pixelSize: Theme.fontMd
                                                    font.weight: Font.DemiBold
                                                    elide: Text.ElideRight
                                                }

                                                Text {
                                                    width: parent.width
                                                    text: modelData.subtitle
                                                    color: Theme.textSecondary
                                                    font.family: Theme.fontFamily
                                                    font.pixelSize: Theme.fontXs
                                                    elide: Text.ElideRight
                                                }
                                            }

                                            Rectangle {
                                                width: Math.max(78, jumpLbl.implicitWidth + 18)
                                                height: 28
                                                radius: 14
                                                color: Theme.primarySoft
                                                anchors.verticalCenter: parent.verticalCenter

                                                Text {
                                                    id: jumpLbl
                                                    anchors.centerIn: parent
                                                    text: modelData.section.toUpperCase()
                                                    color: Theme.primary
                                                    font.family: Theme.fontFamily
                                                    font.pixelSize: 10
                                                    font.weight: Font.Bold
                                                }
                                            }
                                        }

                                        MouseArea {
                                            id: resMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: {
                                                settingsWin.activeSection = modelData.section
                                                settingsWin.searchQuery = ""
                                            }
                                        }
                                    }
                                }

                                Rectangle {
                                    visible: settingsWin.searchMatches.length === 0
                                    width: parent.width
                                    height: 112
                                    radius: Theme.radiusLg
                                    color: Theme.bgCard
                                    border.width: 1
                                    border.color: Theme.borderSubtle

                                    Column {
                                        anchors.centerIn: parent
                                        spacing: 8
                                        Text {
                                            anchors.horizontalCenter: parent.horizontalCenter
                                            text: "No matching settings found"
                                            color: Theme.textSecondary
                                            font.family: Theme.fontFamily
                                            font.pixelSize: Theme.fontMd
                                        }
                                        ActionButton {
                                            anchors.horizontalCenter: parent.horizontalCenter
                                            text: "Clear search"
                                            onClicked: settingsWin.searchQuery = ""
                                        }
                                    }
                                }
                            }

                        // =====================================================
                        // 1. APPEARANCE
                        // =====================================================
                        Column {
                            visible: settingsWin.searchQuery.trim().length === 0 && settingsWin.activeSection === "appearance"
                            width: parent.width
                            spacing: 14

                            Row {
                                width: parent.width
                                Column {
                                    width: parent.width - 134
                                    spacing: 2
                                    Text { text: "Appearance"; color: Theme.textPrimary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontXl; font.weight: Font.Bold }
                                    Text { text: "Color mode, restrained accent, and touch density."; color: Theme.textSecondary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontSm }
                                }
                                ActionButton {
                                    text: "Reset Defaults"
                                    anchors.verticalCenter: parent.verticalCenter
                                    onClicked: configService.resetAppearanceDefaults()
                                }
                            }

                            Rectangle {
                                width: parent.width
                                implicitHeight: cmCol.implicitHeight + 28
                                radius: Theme.radiusLg
                                color: Theme.bgCard
                                border.width: 1
                                border.color: Theme.borderSubtle

                                Column {
                                    id: cmCol
                                    anchors.fill: parent
                                    anchors.margins: 14
                                    spacing: 10
                                    Text { text: "Color Mode"; color: Theme.textPrimary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontMd; font.weight: Font.DemiBold }
                                    SegmentedControl {
                                        width: parent.width
                                        currentValue: configService.colorMode
                                        options: [
                                            { value: "light", label: "Light (White / Gray)" },
                                            { value: "dark", label: "Dark (Charcoal)" }
                                        ]
                                        onSelected: (v) => configService.colorMode = v
                                    }
                                }
                            }

                            Rectangle {
                                width: parent.width
                                implicitHeight: 68
                                radius: Theme.radiusLg
                                color: Theme.bgCard
                                border.width: 1
                                border.color: Theme.borderSubtle

                                Row {
                                    anchors.fill: parent
                                    anchors.leftMargin: 14
                                    anchors.rightMargin: 14
                                    Text {
                                        text: "Accent Color"
                                        color: Theme.textPrimary
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontMd
                                        font.weight: Font.DemiBold
                                        anchors.verticalCenter: parent.verticalCenter
                                        width: parent.width - 252
                                    }
                                    Row {
                                        spacing: 10
                                        anchors.verticalCenter: parent.verticalCenter
                                        Repeater {
                                            model: settingsWin.accentPalette
                                            delegate: Rectangle {
                                                required property string modelData
                                                readonly property bool sel: configService.accentColor.toLowerCase() === modelData.toLowerCase()
                                                width: 32; height: 32; radius: 16
                                                color: modelData
                                                border.width: sel ? 3 : 1
                                                border.color: sel ? Theme.textPrimary : Theme.borderStrong
                                                MouseArea {
                                                    anchors.fill: parent
                                                    anchors.margins: -5
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked: configService.accentColor = modelData
                                                }
                                            }
                                        }
                                    }
                                }
                            }

                            Rectangle {
                                width: parent.width
                                implicitHeight: 68
                                radius: Theme.radiusLg
                                color: Theme.bgCard
                                border.width: 1
                                border.color: Theme.borderSubtle

                                Row {
                                    anchors.fill: parent
                                    anchors.leftMargin: 14
                                    anchors.rightMargin: 14
                                    Column {
                                        width: parent.width - 64
                                        anchors.verticalCenter: parent.verticalCenter
                                        Text { text: "Touch-Optimized Sizing"; color: Theme.textPrimary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontMd; font.weight: Font.DemiBold }
                                        Text { text: "44–48px minimum hit targets for 10.1\" tablet fingers"; color: Theme.textMuted; font.family: Theme.fontFamily; font.pixelSize: Theme.fontXs }
                                    }
                                    SettingSwitch {
                                        anchors.verticalCenter: parent.verticalCenter
                                        checked: configService.touchMode
                                        onToggled: (v) => configService.touchMode = v
                                    }
                                }
                            }

                            // Unified External OS Theme Sync Card (Openbox + LXQt + Qt Widgets)
                            Rectangle {
                                width: parent.width
                                implicitHeight: syncCol.implicitHeight + 28
                                radius: Theme.radiusLg
                                color: Theme.bgCard
                                border.width: 1
                                border.color: Theme.borderSubtle

                                Column {
                                    id: syncCol
                                    anchors.fill: parent
                                    anchors.margins: 14
                                    spacing: 10

                                    Row {
                                        width: parent.width
                                        spacing: 12

                                        Column {
                                            width: parent.width - 178
                                            anchors.verticalCenter: parent.verticalCenter
                                            spacing: 2

                                            Text {
                                                text: "Unified OS Theme Sync"
                                                color: Theme.textPrimary
                                                font.family: Theme.fontFamily
                                                font.pixelSize: Theme.fontMd
                                                font.weight: Font.DemiBold
                                            }
                                            Text {
                                                width: parent.width
                                                wrapMode: Text.Wrap
                                                text: "Applies matching Krane Next Openbox window decorations, LXQt theme, and Qt stylesheet to PCManFM-Qt & external apps."
                                                color: Theme.textSecondary
                                                font.family: Theme.fontFamily
                                                font.pixelSize: Theme.fontXs
                                            }
                                        }

                                        ActionButton {
                                            text: "Apply to Apps"
                                            active: true
                                            width: 164
                                            anchors.verticalCenter: parent.verticalCenter
                                            onClicked: configService.applySystemTheme(configService.colorMode)
                                        }
                                    }

                                    Text {
                                        visible: configService.lastSystemThemeStatus.length > 0
                                        width: parent.width
                                        wrapMode: Text.Wrap
                                        text: configService.lastSystemThemeStatus
                                        color: Theme.primary
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontXs
                                        font.weight: Font.Medium
                                    }
                                }
                            }
                        }

                        // =====================================================
                        // 2. WALLPAPER
                        // =====================================================
                        Column {
                            visible: settingsWin.searchQuery.trim().length === 0 && settingsWin.activeSection === "wallpaper"
                            width: parent.width
                            spacing: 14

                            Column {
                                spacing: 2
                                Text { text: "Wallpaper"; color: Theme.textPrimary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontXl; font.weight: Font.Bold }
                                Text { text: "Desktop background image, scaling mode, and slideshow."; color: Theme.textSecondary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontSm }
                            }

                            Rectangle {
                                width: parent.width
                                implicitHeight: wpCol.implicitHeight + 28
                                radius: Theme.radiusLg
                                color: Theme.bgCard
                                border.width: 1
                                border.color: Theme.borderSubtle

                                Column {
                                    id: wpCol
                                    anchors.fill: parent
                                    anchors.margins: 14
                                    spacing: 12

                                    Text { text: "Current Background"; color: Theme.textPrimary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontMd; font.weight: Font.DemiBold }
                                    Text {
                                        width: parent.width
                                        text: configService.wallpaperPath.length > 0 ? configService.wallpaperPath : "Flat neutral Material surface (default)"
                                        color: Theme.textSecondary
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontXs
                                        elide: Text.ElideMiddle
                                    }

                                    Row {
                                        spacing: 8
                                        ActionButton { text: "Next Wallpaper"; active: true; onClicked: configService.nextWallpaper() }
                                        ActionButton { text: "Use Flat Neutral"; onClicked: configService.wallpaperPath = "" }
                                    }

                                    Text { text: "Scaling Fit Mode"; color: Theme.textPrimary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontMd; font.weight: Font.DemiBold; topPadding: 6 }
                                    SegmentedControl {
                                        width: parent.width
                                        currentValue: configService.wallpaperFit
                                        options: [
                                            { value: "crop", label: "Crop / Fill" },
                                            { value: "fit", label: "Fit Inside" },
                                            { value: "stretch", label: "Stretch" }
                                        ]
                                        onSelected: (v) => configService.wallpaperFit = v
                                    }

                                    Text { text: "Wallpaper Slideshow"; color: Theme.textPrimary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontMd; font.weight: Font.DemiBold; topPadding: 6 }
                                    SegmentedControl {
                                        width: parent.width
                                        currentValue: String(configService.slideshowSeconds)
                                        options: [
                                            { value: "0", label: "Off" },
                                            { value: "60", label: "1 min" },
                                            { value: "300", label: "5 min" },
                                            { value: "900", label: "15 min" }
                                        ]
                                        onSelected: (v) => configService.slideshowSeconds = parseInt(v, 10)
                                    }
                                }
                            }
                        }

                        // =====================================================
                        // 3. PANEL & TASKBAR
                        // =====================================================
                        Column {
                            visible: settingsWin.searchQuery.trim().length === 0 && settingsWin.activeSection === "panel"
                            width: parent.width
                            spacing: 14

                            Row {
                                width: parent.width
                                Column {
                                    width: parent.width - 134
                                    spacing: 2
                                    Text { text: "Panel & Taskbar"; color: Theme.textPrimary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontXl; font.weight: Font.Bold }
                                    Text { text: "Visibility, edge position, size, opacity, and visible items."; color: Theme.textSecondary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontSm }
                                }
                                ActionButton {
                                    text: "Reset Defaults"
                                    anchors.verticalCenter: parent.verticalCenter
                                    onClicked: configService.resetPanelDefaults()
                                }
                            }

                            // Live miniature preview
                            Rectangle {
                                width: parent.width
                                height: 84
                                radius: Theme.radiusLg
                                color: Theme.bgDesktopTop
                                border.width: 1
                                border.color: Theme.borderSubtle
                                clip: true

                                Rectangle {
                                    width: configService.panelFloating
                                        ? Math.max(120, Math.min(parent.width - configService.panelHorizontalMargin, parent.width * (configService.panelWidthPercent / 100.0)))
                                        : parent.width
                                    height: Math.max(20, Math.round(configService.panelHeight * 0.56))
                                    opacity: configService.panelOpacity
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    anchors.top: configService.panelPosition === "top" ? parent.top : undefined
                                    anchors.bottom: configService.panelPosition === "top" ? undefined : parent.bottom
                                    anchors.topMargin: configService.panelPosition === "top" && configService.panelFloating ? 8 : 0
                                    anchors.bottomMargin: configService.panelPosition !== "top" && configService.panelFloating ? 8 : 0
                                    radius: configService.panelFloating ? Math.round(configService.panelCornerRadius * 0.6) : 0
                                    color: Theme.bgPanelOpaque
                                    border.width: 1
                                    border.color: Theme.borderStrong

                                    Row {
                                        anchors.verticalCenter: parent.verticalCenter
                                        anchors.horizontalCenter: configService.panelIconAlignment === "center" ? parent.horizontalCenter : undefined
                                        anchors.left: configService.panelIconAlignment === "left" ? parent.left : undefined
                                        anchors.leftMargin: 10
                                        spacing: 6
                                        Rectangle { visible: configService.panelShowLauncher; width: 14; height: 14; radius: 4; color: Theme.primary }
                                        Rectangle { visible: configService.panelShowPinnedApps; width: 14; height: 14; radius: 3; color: Theme.bgTrack }
                                        Rectangle { visible: configService.panelShowRunningApps; width: 42; height: 14; radius: 3; color: Theme.dockChipActive }
                                        Rectangle { visible: configService.panelShowTray; width: 12; height: 10; radius: 2; color: Theme.textMuted }
                                        Rectangle { visible: configService.panelShowClock; width: 28; height: 10; radius: 2; color: Theme.textPrimary }
                                    }
                                }
                            }

                            Rectangle {
                                width: parent.width
                                implicitHeight: pVisCol.implicitHeight + 28
                                radius: Theme.radiusLg
                                color: Theme.bgCard
                                border.width: 1
                                border.color: Theme.borderSubtle

                                Column {
                                    id: pVisCol
                                    anchors.fill: parent
                                    anchors.margins: 14
                                    spacing: 12

                                    Text { text: "Visibility Mode"; color: Theme.textPrimary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontMd; font.weight: Font.DemiBold }
                                    SegmentedControl {
                                        width: parent.width
                                        currentValue: configService.panelVisibility
                                        options: [
                                            { value: "always", label: "Always Show" },
                                            { value: "auto", label: "Auto-Hide" },
                                            { value: "intelligent", label: "Intelligent" },
                                            { value: "never", label: "Never" }
                                        ]
                                        onSelected: (v) => configService.panelVisibility = v
                                    }
                                    Text {
                                        width: parent.width
                                        wrapMode: Text.Wrap
                                        color: Theme.textMuted
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontXs
                                        text: {
                                            if (configService.panelVisibility === "auto") return "Slides away when idle; move pointer or swipe at screen edge to reveal."
                                            if (configService.panelVisibility === "intelligent") return "Hides on empty desktop; appears when an app window opens (" + windowManager.openAppWindowCount + " open now)."
                                            if (configService.panelVisibility === "never") return "Panel stays hidden until re-enabled."
                                            return "Panel appears automatically on every login and reserves workspace edge space."
                                        }
                                    }

                                    Text { text: "Position"; color: Theme.textPrimary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontMd; font.weight: Font.DemiBold }
                                    SegmentedControl {
                                        width: parent.width
                                        currentValue: configService.panelPosition
                                        options: [
                                            { value: "bottom", label: "Bottom Edge" },
                                            { value: "top", label: "Top Edge" }
                                        ]
                                        onSelected: (v) => configService.panelPosition = v
                                    }

                                    Text { text: "Icon Alignment"; color: Theme.textPrimary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontMd; font.weight: Font.DemiBold }
                                    SegmentedControl {
                                        width: parent.width
                                        currentValue: configService.panelIconAlignment
                                        options: [
                                            { value: "left", label: "Left" },
                                            { value: "center", label: "Center" }
                                        ]
                                        onSelected: (v) => configService.panelIconAlignment = v
                                    }
                                }
                            }

                            Rectangle {
                                width: parent.width
                                implicitHeight: pDimCol.implicitHeight + 28
                                radius: Theme.radiusLg
                                color: Theme.bgCard
                                border.width: 1
                                border.color: Theme.borderSubtle

                                Column {
                                    id: pDimCol
                                    anchors.fill: parent
                                    anchors.margins: 14
                                    spacing: 12

                                    Row {
                                        width: parent.width
                                        Text { text: "Floating Panel Style"; color: Theme.textPrimary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontMd; font.weight: Font.DemiBold; width: parent.width - 64; anchors.verticalCenter: parent.verticalCenter }
                                        SettingSwitch { checked: configService.panelFloating; onToggled: (v) => configService.panelFloating = v }
                                    }

                                    Column {
                                        width: parent.width; spacing: 2
                                        Row { width: parent.width
                                            Text { text: "Panel Height"; color: Theme.textPrimary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontSm; width: parent.width - 60 }
                                            Text { text: configService.panelHeight + " px"; color: Theme.primary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontSm; font.weight: Font.Bold; horizontalAlignment: Text.AlignRight; width: 60 }
                                        }
                                        StyledSlider { width: parent.width; showReadout: false; from: 36; to: 84; stepSize: 2; value: configService.panelHeight; onUserMoved: (v) => configService.panelHeight = Math.round(v) }
                                    }

                                    Column {
                                        width: parent.width; spacing: 2
                                        Row { width: parent.width
                                            Text { text: "Icon Size"; color: Theme.textPrimary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontSm; width: parent.width - 60 }
                                            Text { text: configService.panelIconSize + " px"; color: Theme.primary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontSm; font.weight: Font.Bold; horizontalAlignment: Text.AlignRight; width: 60 }
                                        }
                                        StyledSlider { width: parent.width; showReadout: false; from: 18; to: 44; stepSize: 1; value: configService.panelIconSize; onUserMoved: (v) => configService.panelIconSize = Math.round(v) }
                                    }

                                    Column {
                                        width: parent.width; spacing: 2
                                        Row { width: parent.width
                                            Text { text: "Panel Opacity"; color: Theme.textPrimary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontSm; width: parent.width - 60 }
                                            Text { text: Math.round(configService.panelOpacity * 100) + "%"; color: Theme.primary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontSm; font.weight: Font.Bold; horizontalAlignment: Text.AlignRight; width: 60 }
                                        }
                                        StyledSlider { width: parent.width; showReadout: false; from: 0.5; to: 1.0; stepSize: 0.02; value: configService.panelOpacity; onUserMoved: (v) => configService.panelOpacity = v }
                                    }

                                    Column {
                                        width: parent.width; spacing: 2
                                        Row { width: parent.width
                                            Text { text: "Horizontal Margins"; color: Theme.textPrimary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontSm; width: parent.width - 60 }
                                            Text { text: configService.panelHorizontalMargin + " px"; color: Theme.primary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontSm; font.weight: Font.Bold; horizontalAlignment: Text.AlignRight; width: 60 }
                                        }
                                        StyledSlider { width: parent.width; showReadout: false; from: 0; to: 48; stepSize: 2; value: configService.panelHorizontalMargin; onUserMoved: (v) => configService.panelHorizontalMargin = Math.round(v) }
                                    }
                                }
                            }

                            Rectangle {
                                width: parent.width
                                implicitHeight: pTogCol.implicitHeight + 28
                                radius: Theme.radiusLg
                                color: Theme.bgCard
                                border.width: 1
                                border.color: Theme.borderSubtle

                                Column {
                                    id: pTogCol
                                    anchors.fill: parent
                                    anchors.margins: 14
                                    spacing: 12

                                    Text { text: "Visible Panel Elements"; color: Theme.textPrimary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontMd; font.weight: Font.DemiBold }

                                    Row { width: parent.width; Text { text: "Show App Launcher"; color: Theme.textPrimary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontSm; width: parent.width - 64; anchors.verticalCenter: parent.verticalCenter } SettingSwitch { checked: configService.panelShowLauncher; onToggled: (v) => configService.panelShowLauncher = v } }
                                    Row { width: parent.width; Text { text: "Show Pinned Apps"; color: Theme.textPrimary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontSm; width: parent.width - 64; anchors.verticalCenter: parent.verticalCenter } SettingSwitch { checked: configService.panelShowPinnedApps; onToggled: (v) => configService.panelShowPinnedApps = v } }
                                    Row { width: parent.width; Text { text: "Show Running Apps"; color: Theme.textPrimary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontSm; width: parent.width - 64; anchors.verticalCenter: parent.verticalCenter } SettingSwitch { checked: configService.panelShowRunningApps; onToggled: (v) => configService.panelShowRunningApps = v } }
                                    Row { width: parent.width; Text { text: "Show Window Labels"; color: Theme.textPrimary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontSm; width: parent.width - 64; anchors.verticalCenter: parent.verticalCenter } SettingSwitch { checked: configService.showWindowLabels; onToggled: (v) => configService.showWindowLabels = v } }
                                    Row { width: parent.width; Text { text: "Show Active Indicator"; color: Theme.textPrimary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontSm; width: parent.width - 64; anchors.verticalCenter: parent.verticalCenter } SettingSwitch { checked: configService.panelShowActiveIndicator; onToggled: (v) => configService.panelShowActiveIndicator = v } }
                                    Row { width: parent.width; Text { text: "Show System Tray"; color: Theme.textPrimary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontSm; width: parent.width - 64; anchors.verticalCenter: parent.verticalCenter } SettingSwitch { checked: configService.panelShowTray; onToggled: (v) => configService.panelShowTray = v } }
                                    Row { width: parent.width; Text { text: "Show Clock"; color: Theme.textPrimary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontSm; width: parent.width - 64; anchors.verticalCenter: parent.verticalCenter } SettingSwitch { checked: configService.panelShowClock; onToggled: (v) => configService.panelShowClock = v } }
                                }
                            }
                        }

                        // =====================================================
                        // 4. WINDOWS (Windows 11-inspired touch controls)
                        // =====================================================
                        Column {
                            visible: settingsWin.searchQuery.trim().length === 0 && settingsWin.activeSection === "windows"
                            width: parent.width
                            spacing: 14

                            Row {
                                width: parent.width
                                Column {
                                    width: parent.width - 134
                                    spacing: 2
                                    Text { text: "Windows"; color: Theme.textPrimary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontXl; font.weight: Font.Bold }
                                    Text { text: "Windows 11-inspired touch title bar and Openbox controls."; color: Theme.textSecondary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontSm }
                                }
                                ActionButton {
                                    text: "Reset Defaults"
                                    anchors.verticalCenter: parent.verticalCenter
                                    onClicked: configService.resetWindowDefaults()
                                }
                            }

                            // Live title bar preview
                            Rectangle {
                                width: parent.width
                                height: configService.windowTitleBarHeight + 36
                                radius: configService.windowRoundedCorners ? Theme.radiusLg : 0
                                color: Theme.bgCard
                                border.width: 1
                                border.color: Theme.borderStrong
                                clip: true

                                WindowTitleBar {
                                    anchors.top: parent.top
                                    width: parent.width
                                    title: "Sample Application Window"
                                    subtitle: "Hover or tap controls"
                                    iconName: "system-file-manager"
                                    active: true
                                    maximized: false
                                    cornerRadius: configService.windowRoundedCorners ? Theme.radiusLg : 0
                                }

                                Text {
                                    anchors.bottom: parent.bottom
                                    anchors.bottomMargin: 8
                                    anchors.left: parent.left
                                    anchors.leftMargin: 16
                                    text: "EWMH minimize, maximize/restore & close wired for X11/Openbox windows"
                                    color: Theme.textMuted
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.fontXs
                                }
                            }

                            Rectangle {
                                width: parent.width
                                implicitHeight: wCol.implicitHeight + 28
                                radius: Theme.radiusLg
                                color: Theme.bgCard
                                border.width: 1
                                border.color: Theme.borderSubtle

                                Column {
                                    id: wCol
                                    anchors.fill: parent
                                    anchors.margins: 14
                                    spacing: 12

                                    Column {
                                        width: parent.width; spacing: 2
                                        Row { width: parent.width
                                            Text { text: "Title Bar Height"; color: Theme.textPrimary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontSm; width: parent.width - 60 }
                                            Text { text: configService.windowTitleBarHeight + " px"; color: Theme.primary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontSm; font.weight: Font.Bold; horizontalAlignment: Text.AlignRight; width: 60 }
                                        }
                                        StyledSlider { width: parent.width; showReadout: false; from: 36; to: 56; stepSize: 2; value: configService.windowTitleBarHeight; onUserMoved: (v) => configService.windowTitleBarHeight = Math.round(v) }
                                    }

                                    Column {
                                        width: parent.width; spacing: 2
                                        Row { width: parent.width
                                            Text { text: "Control Button Width"; color: Theme.textPrimary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontSm; width: parent.width - 60 }
                                            Text { text: configService.windowControlSize + " px"; color: Theme.primary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontSm; font.weight: Font.Bold; horizontalAlignment: Text.AlignRight; width: 60 }
                                        }
                                        StyledSlider { width: parent.width; showReadout: false; from: 34; to: 48; stepSize: 2; value: configService.windowControlSize; onUserMoved: (v) => configService.windowControlSize = Math.round(v) }
                                    }

                                    Row { width: parent.width; Text { text: "Rounded Top Corners"; color: Theme.textPrimary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontSm; width: parent.width - 64; anchors.verticalCenter: parent.verticalCenter } SettingSwitch { checked: configService.windowRoundedCorners; onToggled: (v) => configService.windowRoundedCorners = v } }
                                    Row { width: parent.width; Text { text: "Restrained Red Close Hover"; color: Theme.textPrimary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontSm; width: parent.width - 64; anchors.verticalCenter: parent.verticalCenter } SettingSwitch { checked: configService.windowCloseRedHover; onToggled: (v) => configService.windowCloseRedHover = v } }

                                    Rectangle { width: parent.width; height: 1; color: Theme.borderSubtle }

                                    Text {
                                        text: "External App Decorations (Openbox + LXQt + Qt)"
                                        color: Theme.textPrimary
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontMd
                                        font.weight: Font.DemiBold
                                    }

                                    Text {
                                        width: parent.width
                                        wrapMode: Text.Wrap
                                        color: Theme.textSecondary
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontXs
                                        text: "Installs KraneNext (Light) and KraneNext-Dark Openbox themes with custom geometric XBM buttons, LXQt theme overrides, and unified Qt Widgets QSS (with timestamped backups; Plasma 6 is untouched)."
                                    }

                                    Row {
                                        spacing: 8
                                        ActionButton {
                                            text: "Sync Current (" + configService.colorMode + ")"
                                            active: true
                                            onClicked: configService.applySystemTheme(configService.colorMode)
                                        }
                                        ActionButton {
                                            text: "Sync Light"
                                            onClicked: configService.applySystemTheme("light")
                                        }
                                        ActionButton {
                                            text: "Sync Dark"
                                            onClicked: configService.applySystemTheme("dark")
                                        }
                                    }

                                    Text {
                                        visible: configService.lastSystemThemeStatus.length > 0
                                        width: parent.width
                                        wrapMode: Text.Wrap
                                        text: configService.lastSystemThemeStatus
                                        color: Theme.primary
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontXs
                                        font.weight: Font.Medium
                                    }
                                }
                            }
                        }

                        // =====================================================
                        // 5. WIDGETS (Full Manager + Add Widget Gallery)
                        // =====================================================
                        Column {
                            visible: settingsWin.searchQuery.trim().length === 0 && settingsWin.activeSection === "widgets"
                            width: parent.width
                            spacing: 14

                            Row {
                                width: parent.width
                                Column {
                                    width: parent.width - 230
                                    spacing: 2
                                    Text { text: "Widgets"; color: Theme.textPrimary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontXl; font.weight: Font.Bold }
                                    Text { text: "Add, remove, reorder, resize, and configure desktop tiles."; color: Theme.textSecondary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontSm }
                                }
                                Row {
                                    spacing: 6
                                    anchors.verticalCenter: parent.verticalCenter
                                    ActionButton {
                                        text: configService.editWidgets ? "Done Editing" : "Drag Mode"
                                        active: configService.editWidgets
                                        onClicked: {
                                            configService.showWidgets = true
                                            configService.editWidgets = !configService.editWidgets
                                        }
                                    }
                                    ActionButton {
                                        text: "Reset Grid"
                                        onClicked: configService.resetWidgetLayout()
                                    }
                                }
                            }

                            // Master toggle
                            Rectangle {
                                width: parent.width
                                implicitHeight: 62
                                radius: Theme.radiusLg
                                color: Theme.bgCard
                                border.width: 1
                                border.color: Theme.borderSubtle

                                Row {
                                    anchors.fill: parent
                                    anchors.leftMargin: 14
                                    anchors.rightMargin: 14
                                    spacing: 10
                                    Text { text: "Show Desktop Widgets"; color: Theme.textPrimary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontMd; font.weight: Font.DemiBold; width: Math.max(120, parent.width - 260); anchors.verticalCenter: parent.verticalCenter }
                                    ActionButton {
                                        text: "Load Reference Grid"
                                        active: true
                                        implicitHeight: 34
                                        horizontalPadding: 12
                                        anchors.verticalCenter: parent.verticalCenter
                                        onClicked: configService.applyReferenceShowcaseLayout()
                                    }
                                    SettingSwitch { anchors.verticalCenter: parent.verticalCenter; checked: configService.showWidgets; onToggled: (v) => configService.showWidgets = v }
                                }
                            }

                            // Active Widgets list
                            Text { text: "ACTIVE WIDGETS"; color: Theme.textMuted; font.family: Theme.fontFamily; font.pixelSize: Theme.fontXs; font.weight: Font.Bold; font.letterSpacing: 1.1 }

                            Column {
                                width: parent.width
                                spacing: 8

                                Repeater {
                                    model: configService.widgetList
                                    delegate: Rectangle {
                                        id: wCard
                                        required property var modelData
                                        required property int index
                                        readonly property var meta: settingsWin.widgetMeta(modelData.type)
                                        readonly property string curSize: modelData.size || "medium"

                                        width: parent.width
                                        implicitHeight: wCardCol.implicitHeight + 24
                                        radius: Theme.radiusLg
                                        color: Theme.bgCard
                                        border.width: 1
                                        border.color: Theme.borderSubtle

                                        Column {
                                            id: wCardCol
                                            anchors.fill: parent
                                            anchors.margins: 12
                                            spacing: 10

                                            Row {
                                                width: parent.width
                                                spacing: 10

                                                AppIcon { iconName: wCard.meta.icon || "preferences-desktop"; size: Theme.iconMd; anchors.verticalCenter: parent.verticalCenter }

                                                Column {
                                                    width: Math.max(100, parent.width - 234)
                                                    anchors.verticalCenter: parent.verticalCenter
                                                    Text {
                                                        text: wCard.meta.name + (wCard.modelData.id !== wCard.modelData.type ? (" (" + wCard.modelData.id + ")") : "")
                                                        color: Theme.textPrimary
                                                        font.family: Theme.fontFamily
                                                        font.pixelSize: Theme.fontMd
                                                        font.weight: Font.DemiBold
                                                        elide: Text.ElideRight
                                                    }
                                                    Text {
                                                        text: "Grid: " + wCard.curSize.toUpperCase() + "  ·  Pos " + Math.round((wCard.modelData.x || 0) * 100) + "%, " + Math.round((wCard.modelData.y || 0) * 100) + "%"
                                                        color: Theme.textMuted
                                                        font.family: Theme.fontFamily
                                                        font.pixelSize: Theme.fontXs
                                                    }
                                                }

                                                ActionButton { glyph: "↑"; implicitHeight: 34; horizontalPadding: 9; onClicked: configService.moveWidgetOrder(wCard.modelData.id, -1) }
                                                ActionButton { glyph: "↓"; implicitHeight: 34; horizontalPadding: 9; onClicked: configService.moveWidgetOrder(wCard.modelData.id, 1) }
                                                SettingSwitch {
                                                    anchors.verticalCenter: parent.verticalCenter
                                                    checked: wCard.modelData.enabled !== false
                                                    onToggled: (v) => configService.setWidgetEnabled(wCard.modelData.id, v)
                                                }
                                                ActionButton {
                                                    text: "Remove"
                                                    danger: true
                                                    implicitHeight: 34
                                                    horizontalPadding: 10
                                                    onClicked: configService.removeWidget(wCard.modelData.id)
                                                }
                                            }

                                            // Size preset + quick configure row
                                            Row {
                                                width: parent.width
                                                spacing: 8

                                                SegmentedControl {
                                                    width: 356
                                                    implicitHeight: 34
                                                    currentValue: wCard.curSize
                                                    options: [
                                                        { value: "small", label: "Small" },
                                                        { value: "medium", label: "Med" },
                                                        { value: "tall", label: "Tall" },
                                                        { value: "large", label: "Large" },
                                                        { value: "wide", label: "Wide" }
                                                    ]
                                                    onSelected: (v) => configService.setWidgetSizePreset(wCard.modelData.id, v)
                                                }

                                                ActionButton {
                                                    visible: wCard.modelData.type === "weather"
                                                    text: "Configure"
                                                    implicitHeight: 34
                                                    onClicked: settingsWin.activeSection = "weather"
                                                }
                                                ActionButton {
                                                    visible: wCard.modelData.type === "clock"
                                                    text: (wCard.modelData.use24h === undefined ? "Global Clock" : (wCard.modelData.use24h ? "24h" : "12h"))
                                                    implicitHeight: 34
                                                    onClicked: {
                                                        const nextVal = !(wCard.modelData.use24h !== undefined ? wCard.modelData.use24h : configService.use24HourClock)
                                                        configService.setWidgetOption(wCard.modelData.id, "use24h", nextVal)
                                                    }
                                                }
                                                ActionButton {
                                                    text: "←"
                                                    implicitHeight: 34
                                                    horizontalPadding: 8
                                                    onClicked: configService.setWidgetPosition(wCard.modelData.id, Math.max(0.0, (wCard.modelData.x || 0) - 0.04), wCard.modelData.y || 0.02)
                                                }
                                                ActionButton {
                                                    text: "↑"
                                                    implicitHeight: 34
                                                    horizontalPadding: 8
                                                    onClicked: configService.setWidgetPosition(wCard.modelData.id, wCard.modelData.x || 0.0125, Math.max(0.0, (wCard.modelData.y || 0) - 0.04))
                                                }
                                                ActionButton {
                                                    text: "→"
                                                    implicitHeight: 34
                                                    horizontalPadding: 8
                                                    onClicked: configService.setWidgetPosition(wCard.modelData.id, Math.min(0.84, (wCard.modelData.x || 0) + 0.04), wCard.modelData.y || 0.02)
                                                }
                                                ActionButton {
                                                    text: "↓"
                                                    implicitHeight: 34
                                                    horizontalPadding: 8
                                                    onClicked: configService.setWidgetPosition(wCard.modelData.id, wCard.modelData.x || 0.0125, Math.min(0.80, (wCard.modelData.y || 0) + 0.04))
                                                }
                                            }
                                        }
                                    }
                                }
                            }

                            // Add Widget Gallery
                            Text { text: "ADD WIDGET GALLERY"; color: Theme.textMuted; font.family: Theme.fontFamily; font.pixelSize: Theme.fontXs; font.weight: Font.Bold; font.letterSpacing: 1.1; topPadding: 8 }

                            Grid {
                                width: parent.width
                                columns: settingsWin.compactLayout ? 1 : 2
                                columnSpacing: 10
                                rowSpacing: 10

                                Repeater {
                                    model: configService.widgetCatalog()
                                    delegate: Rectangle {
                                        id: catCard
                                        required property var modelData
                                        readonly property var existingEntry: settingsWin.widgetEntryForType(modelData.type)
                                        readonly property bool isPresent: existingEntry !== null
                                        readonly property bool isEnabled: existingEntry !== null && existingEntry.enabled !== false
                                        width: settingsWin.compactLayout ? parent.width : ((parent.width - 10) / 2)
                                        height: 92
                                        radius: Theme.radiusLg
                                        color: Theme.bgCard
                                        border.width: 1
                                        border.color: Theme.borderSubtle

                                        Row {
                                            anchors.fill: parent
                                            anchors.margins: 12
                                            spacing: 12

                                            Rectangle {
                                                width: 48; height: 48; radius: Theme.radiusMd
                                                color: Theme.bgSurface
                                                border.width: 1
                                                border.color: Theme.borderSubtle
                                                anchors.verticalCenter: parent.verticalCenter
                                                AppIcon { anchors.centerIn: parent; iconName: catCard.modelData.icon; size: 26 }
                                            }

                                            Column {
                                                anchors.verticalCenter: parent.verticalCenter
                                                width: Math.max(80, parent.width - 148)
                                                spacing: 2

                                                Text { text: catCard.modelData.name; color: Theme.textPrimary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontMd; font.weight: Font.DemiBold }
                                                Text { text: catCard.modelData.description; color: Theme.textSecondary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontXs; wrapMode: Text.WordWrap; maximumLineCount: 2; width: parent.width }
                                                Text {
                                                    text: catCard.isEnabled ? "Added on desktop" : (catCard.isPresent ? "Added (disabled)" : "Not added")
                                                    color: catCard.isEnabled ? Theme.primary : Theme.textMuted
                                                    font.family: Theme.fontFamily
                                                    font.pixelSize: 10
                                                    font.weight: Font.Bold
                                                }
                                            }

                                            ActionButton {
                                                text: catCard.isEnabled ? "Added" : (catCard.isPresent ? "Enable" : "Add")
                                                active: !catCard.isEnabled
                                                enabled: !catCard.isEnabled
                                                opacity: enabled ? 1.0 : 0.55
                                                anchors.verticalCenter: parent.verticalCenter
                                                implicitHeight: 38
                                                horizontalPadding: 14
                                                onClicked: {
                                                    if (!catCard.isPresent) {
                                                        configService.addWidget(catCard.modelData.type)
                                                    } else if (!catCard.isEnabled) {
                                                        configService.setWidgetEnabled(catCard.existingEntry.id, true)
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        // =====================================================
                        // 6. WEATHER
                        // =====================================================
                        Column {
                            visible: settingsWin.searchQuery.trim().length === 0 && settingsWin.activeSection === "weather"
                            width: parent.width
                            spacing: 14

                            Row {
                                width: parent.width
                                Column {
                                    width: parent.width - 120
                                    spacing: 2
                                    Text { text: "Weather"; color: Theme.textPrimary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontXl; font.weight: Font.Bold }
                                    Text { text: "Open-Meteo forecast, Celsius default, and animated SVG icons."; color: Theme.textSecondary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontSm }
                                }
                                ActionButton {
                                    text: "Refresh"
                                    active: true
                                    anchors.verticalCenter: parent.verticalCenter
                                    onClicked: weatherService.refresh(true)
                                }
                            }

                            // Location search
                            Rectangle {
                                width: parent.width
                                implicitHeight: wSearchCol.implicitHeight + 28
                                radius: Theme.radiusLg
                                color: Theme.bgCard
                                border.width: 1
                                border.color: Theme.borderSubtle

                                Column {
                                    id: wSearchCol
                                    anchors.fill: parent
                                    anchors.margins: 14
                                    spacing: 10

                                    Row {
                                        width: parent.width
                                        spacing: 8

                                        TextField {
                                            id: cityField
                                            width: parent.width - 104
                                            height: Theme.controlHeight
                                            placeholderText: "Search city (e.g. Montreal, Berlin, Tokyo)..."
                                            color: Theme.textPrimary
                                            font.family: Theme.fontFamily
                                            font.pixelSize: Theme.fontMd
                                            background: Rectangle { radius: Theme.radiusMd; color: Theme.bgSurface; border.width: 1; border.color: cityField.activeFocus ? Theme.primary : Theme.borderSubtle }
                                            onAccepted: weatherService.searchCities(cityField.text)
                                        }

                                        ActionButton {
                                            text: "Search"
                                            active: true
                                            width: 96
                                            onClicked: weatherService.searchCities(cityField.text)
                                        }
                                    }

                                    Text {
                                        visible: weatherService.hasLocation
                                        text: "Active city: " + weatherService.city + (weatherService.country.length > 0 ? (", " + weatherService.country) : "") + "  (" + weatherService.conditionLabel + ", " + weatherService.displayTemperature + "°" + weatherService.unit + ")"
                                        color: Theme.textPrimary
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontSm
                                        font.weight: Font.Medium
                                    }

                                    Column {
                                        width: parent.width
                                        spacing: 4
                                        visible: weatherService.searchResults.length > 0
                                        Repeater {
                                            model: weatherService.searchResults
                                            delegate: ActionButton {
                                                required property var modelData
                                                width: parent.width
                                                text: modelData.name + (modelData.admin1 ? (", " + modelData.admin1) : "") + (modelData.country ? (" — " + modelData.country) : "")
                                                onClicked: {
                                                    configService.setWeatherLocation(modelData.name, modelData.country || "", modelData.latitude, modelData.longitude)
                                                    cityField.text = ""
                                                }
                                            }
                                        }
                                    }

                                    Row {
                                        spacing: 8
                                        visible: weatherService.hasLocation
                                        ActionButton { text: "Clear Location"; danger: true; onClicked: configService.clearWeatherLocation() }
                                    }

                                    Text { text: "Temperature Unit"; color: Theme.textPrimary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontMd; font.weight: Font.DemiBold; topPadding: 6 }
                                    SegmentedControl {
                                        width: parent.width
                                        currentValue: configService.weatherUnit
                                        options: [
                                            { value: "C", label: "Celsius (°C)" },
                                            { value: "F", label: "Fahrenheit (°F)" }
                                        ]
                                        onSelected: (v) => configService.weatherUnit = v
                                    }

                                    Row { width: parent.width; Text { text: "Show High / Low"; color: Theme.textPrimary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontSm; width: parent.width - 64; anchors.verticalCenter: parent.verticalCenter } SettingSwitch { checked: configService.weatherShowHighLow; onToggled: (v) => configService.weatherShowHighLow = v } }
                                }
                            }

                            // All 10 animated weather condition previews
                            Text { text: "ANIMATED SVG ICON SET (10 CONDITIONS)"; color: Theme.textMuted; font.family: Theme.fontFamily; font.pixelSize: Theme.fontXs; font.weight: Font.Bold; font.letterSpacing: 1.1 }

                            Grid {
                                width: parent.width
                                columns: 5
                                columnSpacing: 8
                                rowSpacing: 8

                                Repeater {
                                    model: settingsWin.weatherPreviewItems
                                    delegate: Rectangle {
                                        required property var modelData
                                        width: Math.max(92, (parent.width - 32) / 5)
                                        height: 82
                                        radius: Theme.radiusMd
                                        color: weatherService.conditionCategory === modelData.cond ? Theme.primarySoft : Theme.bgCard
                                        border.width: 1
                                        border.color: weatherService.conditionCategory === modelData.cond ? Theme.primary : Theme.borderSubtle

                                        Column {
                                            anchors.centerIn: parent
                                            spacing: 2
                                            WeatherIcon {
                                                anchors.horizontalCenter: parent.horizontalCenter
                                                condition: modelData.cond
                                                size: 46
                                                previewMode: true
                                                active: settingsWin.visible && settingsWin.activeSection === "weather"
                                            }
                                            Text {
                                                anchors.horizontalCenter: parent.horizontalCenter
                                                text: modelData.label
                                                color: Theme.textSecondary
                                                font.family: Theme.fontFamily
                                                font.pixelSize: 10
                                                font.weight: Font.Medium
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        // =====================================================
                        // 7. ICONS
                        // =====================================================
                        Column {
                            visible: settingsWin.searchQuery.trim().length === 0 && settingsWin.activeSection === "icons"
                            width: parent.width
                            spacing: 14

                            Column {
                                spacing: 2
                                Text { text: "Icons"; color: Theme.textPrimary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontXl; font.weight: Font.Bold }
                                Text { text: "Coherent system icon theme applied across shell and apps."; color: Theme.textSecondary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontSm }
                            }

                            Rectangle {
                                width: parent.width
                                implicitHeight: iCol.implicitHeight + 28
                                radius: Theme.radiusLg
                                color: Theme.bgCard
                                border.width: 1
                                border.color: Theme.borderSubtle

                                Column {
                                    id: iCol
                                    anchors.fill: parent
                                    anchors.margins: 14
                                    spacing: 12

                                    Text { text: "Active theme: " + configService.resolveEffectiveIconTheme(); color: Theme.textPrimary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontMd; font.weight: Font.DemiBold }

                                    SettingDropdown {
                                        width: parent.width
                                        model: settingsWin.detectedThemes
                                        currentIndex: {
                                            if (!configService.iconTheme || configService.iconTheme.length === 0) return 0
                                            const idx = settingsWin.detectedThemes.indexOf(configService.iconTheme)
                                            return idx >= 0 ? idx : 0
                                        }
                                        onActivated: (idx) => {
                                            configService.iconTheme = (idx === 0) ? "" : settingsWin.detectedThemes[idx]
                                        }
                                    }

                                    Row {
                                        spacing: 18
                                        Repeater {
                                            model: ["system-file-manager", "utilities-terminal", "firefox", "preferences-system", "network-wireless-signal-excellent", "audio-volume-high", "battery-good"]
                                            delegate: AppIcon { required property string modelData; iconName: modelData; size: 34 }
                                        }
                                    }
                                }
                            }
                        }

                        // =====================================================
                        // 8. TYPOGRAPHY
                        // =====================================================
                        Column {
                            visible: settingsWin.searchQuery.trim().length === 0 && settingsWin.activeSection === "typography"
                            width: parent.width
                            spacing: 14

                            Column {
                                spacing: 2
                                Text { text: "Typography"; color: Theme.textPrimary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontXl; font.weight: Font.Bold }
                                Text { text: "System font family, base size, and tablet reading scale."; color: Theme.textSecondary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontSm }
                            }

                            Rectangle {
                                width: parent.width
                                implicitHeight: tCol.implicitHeight + 28
                                radius: Theme.radiusLg
                                color: Theme.bgCard
                                border.width: 1
                                border.color: Theme.borderSubtle

                                Column {
                                    id: tCol
                                    anchors.fill: parent
                                    anchors.margins: 14
                                    spacing: 12

                                    Text { text: "Font Family"; color: Theme.textPrimary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontMd; font.weight: Font.DemiBold }
                                    SettingDropdown {
                                        width: parent.width
                                        model: settingsWin.detectedFonts
                                        currentIndex: Math.max(0, settingsWin.detectedFonts.indexOf(configService.fontFamily))
                                        onActivated: (idx) => {
                                            if (idx >= 0 && idx < settingsWin.detectedFonts.length) {
                                                configService.fontFamily = settingsWin.detectedFonts[idx]
                                            }
                                        }
                                    }

                                    Column {
                                        width: parent.width; spacing: 2
                                        Row { width: parent.width
                                            Text { text: "Base Font Size"; color: Theme.textPrimary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontSm; width: parent.width - 60 }
                                            Text { text: configService.fontSize + " px"; color: Theme.primary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontSm; font.weight: Font.Bold; horizontalAlignment: Text.AlignRight; width: 60 }
                                        }
                                        StyledSlider { width: parent.width; showReadout: false; from: 10; to: 20; stepSize: 1; value: configService.fontSize; onUserMoved: (v) => configService.fontSize = Math.round(v) }
                                    }

                                    Column {
                                        width: parent.width; spacing: 2
                                        Row { width: parent.width
                                            Text { text: "Font Scaling"; color: Theme.textPrimary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontSm; width: parent.width - 60 }
                                            Text { text: Math.round(configService.fontScale * 100) + "%"; color: Theme.primary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontSm; font.weight: Font.Bold; horizontalAlignment: Text.AlignRight; width: 60 }
                                        }
                                        StyledSlider { width: parent.width; showReadout: false; from: 0.8; to: 1.5; stepSize: 0.05; value: configService.fontScale; onUserMoved: (v) => configService.fontScale = v }
                                    }

                                    Rectangle { width: parent.width; height: 1; color: Theme.borderSubtle }
                                    Text { text: "Display Heading · 1920×1200"; color: Theme.textPrimary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontXl; font.weight: Font.Bold }
                                    Text { text: "Body copy optimized for comfortable 10.1-inch tablet reading distance."; color: Theme.textSecondary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontMd }
                                    Text { text: "CAPTION · STATUS · TIMESTAMP"; color: Theme.textMuted; font.family: Theme.fontFamily; font.pixelSize: Theme.fontXs; font.weight: Font.Bold; font.letterSpacing: 0.8 }
                                }
                            }
                        }

                        // =====================================================
                        // 9. PERFORMANCE
                        // =====================================================
                        Column {
                            visible: settingsWin.searchQuery.trim().length === 0 && settingsWin.activeSection === "performance"
                            width: parent.width
                            spacing: 14

                            Row {
                                width: parent.width
                                Column {
                                    width: parent.width - 134
                                    spacing: 2
                                    Text { text: "Performance"; color: Theme.textPrimary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontXl; font.weight: Font.Bold }
                                    Text { text: "Motion tuning for MediaTek MT8183 Mali-G72 & 4 GB RAM."; color: Theme.textSecondary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontSm }
                                }
                                ActionButton {
                                    text: "Reset Defaults"
                                    anchors.verticalCenter: parent.verticalCenter
                                    onClicked: configService.resetAnimationDefaults()
                                }
                            }

                            Rectangle {
                                width: parent.width
                                implicitHeight: pfCol.implicitHeight + 28
                                radius: Theme.radiusLg
                                color: Theme.bgCard
                                border.width: 1
                                border.color: Theme.borderSubtle

                                Column {
                                    id: pfCol
                                    anchors.fill: parent
                                    anchors.margins: 14
                                    spacing: 12

                                    Row { width: parent.width; Text { text: "Enable Animations"; color: Theme.textPrimary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontMd; font.weight: Font.DemiBold; width: parent.width - 64; anchors.verticalCenter: parent.verticalCenter } SettingSwitch { checked: configService.animationsEnabled; onToggled: (v) => configService.animationsEnabled = v } }
                                    Row { width: parent.width; Text { text: "Reduce Motion"; color: Theme.textPrimary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontMd; font.weight: Font.DemiBold; width: parent.width - 64; anchors.verticalCenter: parent.verticalCenter } SettingSwitch { checked: configService.reduceMotion; onToggled: (v) => configService.reduceMotion = v } }

                                    Text { text: "Animation Intensity"; color: Theme.textPrimary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontSm; font.weight: Font.DemiBold }
                                    SegmentedControl {
                                        width: parent.width
                                        currentValue: configService.animationIntensity
                                        options: [
                                            { value: "subtle", label: "Subtle" },
                                            { value: "balanced", label: "Balanced" },
                                            { value: "expressive", label: "Expressive" }
                                        ]
                                        onSelected: (v) => configService.animationIntensity = v
                                    }

                                    Column {
                                        width: parent.width; spacing: 2
                                        Row { width: parent.width
                                            Text { text: "Animation Speed"; color: Theme.textPrimary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontSm; width: parent.width - 60 }
                                            Text { text: configService.animationSpeed.toFixed(2) + "×"; color: Theme.primary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontSm; font.weight: Font.Bold; horizontalAlignment: Text.AlignRight; width: 60 }
                                        }
                                        StyledSlider { width: parent.width; showReadout: false; from: 0.5; to: 2.0; stepSize: 0.1; value: configService.animationSpeed; onUserMoved: (v) => configService.animationSpeed = v }
                                    }

                                    Text { text: "Ambient Widget Motion"; color: Theme.textPrimary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontSm; font.weight: Font.DemiBold }
                                    SegmentedControl {
                                        width: parent.width
                                        currentValue: configService.ambientAnimations
                                        options: [
                                            { value: "smart", label: "Smart (Recommended)" },
                                            { value: "continuous", label: "Continuous" },
                                            { value: "off", label: "Off (Fastest)" }
                                        ]
                                        onSelected: (v) => configService.ambientAnimations = v
                                    }

                                    Rectangle { width: parent.width; height: 1; color: Theme.borderSubtle }
                                    Row { width: parent.width; Text { text: "Auto-Rotate Screen"; color: Theme.textPrimary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontSm; width: parent.width - 64; anchors.verticalCenter: parent.verticalCenter } SettingSwitch { checked: configService.autoRotate; onToggled: (v) => configService.autoRotate = v } }
                                    Row { width: parent.width; Text { text: "24-Hour Clock"; color: Theme.textPrimary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontSm; width: parent.width - 64; anchors.verticalCenter: parent.verticalCenter } SettingSwitch { checked: configService.use24HourClock; onToggled: (v) => configService.use24HourClock = v } }
                                    Text {
                                        text: "Compositor: " + (windowManager.compositorActive ? "Active" : "Inactive (flat opaque fallback)") + "  ·  Zero blur shaders  ·  " + sysStats.renderLoopName + " render loop"
                                        color: Theme.textMuted
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontXs
                                    }
                                }
                            }

                            // Live Lightweight Diagnostics Card (FPS meter active only while viewing this page)
                            Rectangle {
                                id: diagCard
                                width: parent.width
                                implicitHeight: diagCol.implicitHeight + 28
                                radius: Theme.radiusLg
                                color: Theme.bgCard
                                border.width: 1
                                border.color: Theme.borderSubtle

                                property int frameCount: 0
                                property real elapsedSec: 0
                                property int measuredFps: 0

                                FrameAnimation {
                                    running: settingsWin.visible && settingsWin.activeSection === "performance"
                                    onTriggered: {
                                        diagCard.frameCount += 1
                                        diagCard.elapsedSec += frameTime
                                        if (diagCard.elapsedSec >= 0.5) {
                                            diagCard.measuredFps = Math.round(diagCard.frameCount / diagCard.elapsedSec)
                                            diagCard.frameCount = 0
                                            diagCard.elapsedSec = 0
                                        }
                                    }
                                }

                                Column {
                                    id: diagCol
                                    anchors.fill: parent
                                    anchors.margins: 14
                                    spacing: 10

                                    Text {
                                        text: "LIVE DIAGNOSTICS"
                                        color: Theme.textMuted
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontXs
                                        font.weight: Font.Bold
                                        font.letterSpacing: 1.1
                                    }

                                    Grid {
                                        width: parent.width
                                        columns: settingsWin.compactLayout ? 2 : 4
                                        columnSpacing: 12
                                        rowSpacing: 10

                                        Column {
                                            spacing: 2
                                            Text { text: "SHELL RAM"; color: Theme.textMuted; font.family: Theme.fontFamily; font.pixelSize: 10; font.weight: Font.Bold }
                                            Text { text: sysStats.rssMemoryMb.toFixed(1) + " MB"; color: Theme.textPrimary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontLg; font.weight: Font.Bold }
                                        }
                                        Column {
                                            spacing: 2
                                            Text { text: "RENDER LOOP"; color: Theme.textMuted; font.family: Theme.fontFamily; font.pixelSize: 10; font.weight: Font.Bold }
                                            Text { text: sysStats.renderLoopName; color: Theme.textPrimary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontLg; font.weight: Font.Bold }
                                        }
                                        Column {
                                            spacing: 2
                                            Text { text: "SETTINGS FPS"; color: Theme.textMuted; font.family: Theme.fontFamily; font.pixelSize: 10; font.weight: Font.Bold }
                                            Text { text: diagCard.measuredFps > 0 ? (diagCard.measuredFps + " fps") : "—"; color: Theme.primary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontLg; font.weight: Font.Bold }
                                        }
                                        Column {
                                            spacing: 2
                                            Text { text: "WIDGETS / APPS"; color: Theme.textMuted; font.family: Theme.fontFamily; font.pixelSize: 10; font.weight: Font.Bold }
                                            Text { text: configService.widgetList.length + " / " + windowManager.openAppWindowCount; color: Theme.textPrimary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontLg; font.weight: Font.Bold }
                                        }
                                    }

                                    Text {
                                        width: parent.width
                                        wrapMode: Text.Wrap
                                        color: Theme.textMuted
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontXs
                                        text: "CPU " + Math.round(sysStats.cpuUsage * 100) + "%  ·  Temp " + (sysStats.temperatureC > 0 ? (Math.round(sysStats.temperatureC) + "°C") : "N/A") + "  ·  Desktop ambient active: " + (Theme.desktopActive ? "Yes" : "Paused")
                                    }
                                }
                            }
                        }

                        // =====================================================
                        // 9b. SYSTEM UPDATE (Built-in GitHub Updater)
                        // =====================================================
                        SystemUpdatePage {
                            visible: settingsWin.searchQuery.trim().length === 0 && settingsWin.activeSection === "update"
                            width: parent.width
                        }

                        // =====================================================
                        // 10. ABOUT KRANE NEXT
                        // =====================================================
                        Column {
                            visible: settingsWin.searchQuery.trim().length === 0 && settingsWin.activeSection === "about"
                            width: parent.width
                            spacing: 14

                            Column {
                                spacing: 2
                                Text { text: "About Krane Next"; color: Theme.textPrimary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontXl; font.weight: Font.Bold }
                                Text { text: "Lightweight Qt 6 / QML tablet shell for Arch Linux ARM."; color: Theme.textSecondary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontSm }
                            }

                            Rectangle {
                                width: parent.width
                                implicitHeight: abCol.implicitHeight + 28
                                radius: Theme.radiusLg
                                color: Theme.bgCard
                                border.width: 1
                                border.color: Theme.borderSubtle

                                Column {
                                    id: abCol
                                    anchors.fill: parent
                                    anchors.margins: 14
                                    spacing: 8

                                    Text { text: "Krane Next v0.2.0"; color: Theme.textPrimary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontLg; font.weight: Font.Bold }
                                    Text { text: "Target Hardware: Lenovo Chromebook Duet (Krane · MT8183 · Mali-G72 · 4 GB RAM)"; color: Theme.textSecondary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontSm }
                                    Text { text: "Display: 10.1-inch Full HD (1920×1200 landscape / 1200×1920 portrait)"; color: Theme.textSecondary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontSm }
                                    Text { text: "Session Stack: X11 / Openbox / LXQt 2 / Qt 6.5+ QML (no Wayland-only deps)"; color: Theme.textSecondary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontSm }
                                    Text { text: "Config Path: ~/.config/krane-next/config.json"; color: Theme.textMuted; font.family: Theme.fontFamily; font.pixelSize: Theme.fontXs }
                                    Rectangle { width: parent.width; height: 1; color: Theme.borderSubtle }
                                    Text {
                                        width: parent.width
                                        wrapMode: Text.Wrap
                                        text: "Plasma 6 safety: krane-next-autostart.sh refuses to disturb KDE Plasma sessions unless explicitly launched with --force or from the dedicated Krane Next XSession."
                                        color: Theme.textMuted
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontXs
                                    }
                                }
                            }
                        }
                    }
                    }
                }
            }
        }
    }
}
