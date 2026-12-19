import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Window
import KraneNext

Window {
    id: settingsWin
    width: 920
    height: 690
    property bool isOpen: shellState.settingsOpen
    property bool closing: false
    property string activeSection: shellState.settingsSection || "appearance"
    property var detectedThemes: []
    property var detectedFonts: []
    property bool previewPulse: false

    readonly property bool compactLayout: width < 680
    readonly property var accentPalette: [
        "#2196F3", "#00BCD4", "#4CAF50", "#FF9800", "#E91E63", "#8B5CF6"
    ]

    visible: false
    color: "transparent"
    flags: Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint | Qt.Tool
    title: "Krane Settings"

    function refreshDiscoveryLists() {
        detectedThemes = ["Auto (Best Installed)"].concat(configService.availableIconThemes())
        detectedFonts = configService.availableFontFamilies()
    }

    function openWindow() {
        closeTimer.stop()
        closing = false
        refreshDiscoveryLists()
        activeSection = shellState.settingsSection || "appearance"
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

    onIsOpenChanged: {
        if (isOpen) openWindow()
        else closeWindow()
    }

    onActiveSectionChanged: {
        if (Theme.motionActive && visible) {
            pageFade.restart()
        }
    }

    Connections {
        target: shellState
        function onSettingsSectionChanged() {
            if (shellState.settingsSection && settingsWin.activeSection !== shellState.settingsSection) {
                settingsWin.activeSection = shellState.settingsSection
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

    // GPU-friendly page switch fade + subtle slide (stopped when hidden)
    ParallelAnimation {
        id: pageFade
        NumberAnimation {
            target: pageScroll
            property: "opacity"
            from: 0.35
            to: 1.0
            duration: Theme.animFast
            easing.type: Theme.easeOut
        }
        NumberAnimation {
            target: pageSlide
            property: "y"
            from: 10
            to: 0
            duration: Theme.animNormal
            easing.type: Theme.easeOut
        }
    }

    GlassCard {
        id: card
        anchors.fill: parent
        radius: Theme.radiusXl
        opacity: 0.0
        scale: Theme.popupStartScale
        transformOrigin: Item.Center

        Behavior on opacity {
            NumberAnimation { duration: Theme.animNormal; easing.type: Theme.easeOut }
        }
        Behavior on scale {
            NumberAnimation {
                duration: Theme.animNormal
                easing.type: settingsWin.closing ? Theme.easeIn : Theme.easeSpring
                easing.overshoot: Theme.springOvershoot * 0.55
            }
        }

        Column {
            anchors.fill: parent

            // Title bar
            Item {
                width: parent.width
                height: Theme.toolbarHeight

                Row {
                    anchors.left: parent.left
                    anchors.leftMargin: Theme.spaceLg
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 12

                    AppIcon {
                        iconName: "preferences-desktop-theme"
                        size: Theme.iconLg
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 1

                        Text {
                            text: "Krane Settings"
                            color: Theme.textPrimary
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontLg
                            font.weight: Font.DemiBold
                        }

                        Text {
                            text: "Appearance, bottom panel, motion & tablet preferences"
                            color: Theme.textMuted
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontXs
                        }
                    }
                }

                Row {
                    anchors.right: parent.right
                    anchors.rightMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 6

                    ActionButton {
                        iconName: "preferences-system"
                        text: settingsWin.compactLayout ? "" : "LXQt"
                        horizontalPadding: 10
                        onClicked: appIndex.launchCommand("lxqt-config")
                    }

                    ActionButton {
                        glyph: "×"
                        iconSize: 20
                        horizontalPadding: 10
                        onClicked: shellState.closeAllPopups()
                    }
                }

                Rectangle {
                    anchors.bottom: parent.bottom
                    anchors.left: parent.left
                    anchors.right: parent.right
                    height: 1
                    color: Theme.borderSubtle
                }
            }

            // Compact top tab strip (portrait / narrow window)
            Flickable {
                visible: settingsWin.compactLayout
                width: parent.width
                height: 58
                contentWidth: compactNavRow.implicitWidth + 28
                clip: true
                boundsBehavior: Flickable.StopAtBounds

                Row {
                    id: compactNavRow
                    anchors.verticalCenter: parent.verticalCenter
                    x: 14
                    spacing: 8

                    Repeater {
                        model: [
                            { id: "appearance", label: "Appearance", icon: "preferences-desktop-theme" },
                            { id: "panel", label: "Bottom Panel", icon: "preferences-desktop-display" },
                            { id: "animations", label: "Animations", icon: "preferences-desktop-effects" },
                            { id: "weather", label: "Weather", icon: "weather-few-clouds" },
                            { id: "display", label: "Tablet", icon: "input-tablet" }
                        ]
                        delegate: ActionButton {
                            required property var modelData
                            text: modelData.label
                            iconName: modelData.icon
                            iconSize: Theme.iconSm
                            active: settingsWin.activeSection === modelData.id
                            onClicked: settingsWin.activeSection = modelData.id
                        }
                    }
                }
            }

            // Main body: optional left sidebar + scrollable content page
            Row {
                width: parent.width
                height: parent.height - Theme.toolbarHeight - (settingsWin.compactLayout ? 58 : 0)

                // Sidebar navigation (landscape / wide)
                Rectangle {
                    visible: !settingsWin.compactLayout
                    width: 236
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
                        spacing: 6

                        Repeater {
                            model: [
                                { id: "appearance", label: "Appearance", sub: "Fonts & icon themes", icon: "preferences-desktop-theme" },
                                { id: "panel", label: "Bottom Panel", sub: "Dock size & visibility", icon: "preferences-desktop-display" },
                                { id: "animations", label: "Animations", sub: "Motion & 60 FPS tuning", icon: "preferences-desktop-effects" },
                                { id: "weather", label: "Weather", sub: "City, unit & refresh", icon: "weather-few-clouds" },
                                { id: "display", label: "Display & Tablet", sub: "Rotation, touch & clock", icon: "object-rotate-right" }
                            ]
                            delegate: Rectangle {
                                id: navItem
                                required property var modelData
                                readonly property bool selected: settingsWin.activeSection === modelData.id
                                width: parent.width
                                height: Theme.touchMode ? 62 : 52
                                radius: Theme.radiusMd
                                color: selected
                                    ? Theme.primarySoft
                                    : (navMouse.containsMouse ? Theme.bgSurfaceHover : "transparent")
                                border.width: selected ? 1 : 0
                                border.color: Theme.primaryBorder
                                scale: navMouse.pressed ? Theme.pressScale : 1.0

                                Behavior on color { ColorAnimation { duration: Theme.animFast } }
                                Behavior on scale { NumberAnimation { duration: Theme.animInstant; easing.type: Theme.easeOut } }

                                Row {
                                    anchors.fill: parent
                                    anchors.leftMargin: 12
                                    anchors.rightMargin: 10
                                    spacing: 10

                                    AppIcon {
                                        iconName: navItem.modelData.icon
                                        size: Theme.iconMd
                                        anchors.verticalCenter: parent.verticalCenter
                                    }

                                    Column {
                                        anchors.verticalCenter: parent.verticalCenter
                                        width: parent.width - 36
                                        spacing: 1

                                        Text {
                                            width: parent.width
                                            text: navItem.modelData.label
                                            color: navItem.selected ? Theme.textPrimary : Theme.textSecondary
                                            font.family: Theme.fontFamily
                                            font.pixelSize: Theme.fontMd
                                            font.weight: navItem.selected ? Font.DemiBold : Font.Medium
                                            elide: Text.ElideRight
                                        }

                                        Text {
                                            width: parent.width
                                            text: navItem.modelData.sub
                                            color: Theme.textMuted
                                            font.family: Theme.fontFamily
                                            font.pixelSize: Theme.fontXs
                                            elide: Text.ElideRight
                                        }
                                    }
                                }

                                MouseArea {
                                    id: navMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: settingsWin.activeSection = navItem.modelData.id
                                }
                            }
                        }

                        Item { width: 1; height: 12 }

                        Text {
                            width: parent.width
                            leftPadding: 8
                            text: "Changes apply immediately and save to ~/.config/krane-next/config.json"
                            color: Theme.textMuted
                            font.family: Theme.fontFamily
                            font.pixelSize: Math.max(11, Theme.fontXs - 1)
                            wrapMode: Text.Wrap
                        }
                    }
                }

                // Right scrollable page container
                Flickable {
                    id: pageScroll
                    width: parent.width - (settingsWin.compactLayout ? 0 : 236)
                    height: parent.height
                    contentHeight: pageCol.implicitHeight + Theme.spaceLg * 2
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds

                    transform: Translate { id: pageSlide; y: 0 }
                    ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

                    Column {
                        id: pageCol
                        width: pageScroll.width - Theme.spaceLg * 2
                        x: Theme.spaceLg
                        y: Theme.spaceLg
                        spacing: Theme.spaceMd

                        // ==========================
                        // PAGE 1: APPEARANCE
                        // ==========================
                        Column {
                            visible: settingsWin.activeSection === "appearance"
                            width: parent.width
                            spacing: 14

                            Row {
                                width: parent.width
                                Column {
                                    width: parent.width - 130
                                    spacing: 2
                                    Text {
                                        text: "Appearance"
                                        color: Theme.textPrimary
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontXl
                                        font.weight: Font.DemiBold
                                    }
                                    Text {
                                        text: "Typography, scaling, icon themes, and accent color."
                                        color: Theme.textSecondary
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontSm
                                    }
                                }
                                ActionButton {
                                    text: "Reset Defaults"
                                    anchors.verticalCenter: parent.verticalCenter
                                    onClicked: configService.resetAppearanceDefaults()
                                }
                            }

                            // Live typography & icon preview card
                            Rectangle {
                                width: parent.width
                                implicitHeight: previewCol.implicitHeight + 24
                                radius: Theme.radiusLg
                                color: Theme.bgCard
                                border.width: 1
                                border.color: Theme.borderSubtle

                                Column {
                                    id: previewCol
                                    anchors.fill: parent
                                    anchors.margins: 12
                                    spacing: 10

                                    Text {
                                        text: "LIVE PREVIEW"
                                        color: Theme.textMuted
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Math.max(11, Theme.fontXs - 1)
                                        font.weight: Font.Bold
                                        font.letterSpacing: 1
                                    }

                                    Text {
                                        width: parent.width
                                        text: "Krane Next — Touch Desktop (" + configService.fontFamily + ", " + Theme.fontMd + " px)"
                                        color: Theme.textPrimary
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontLg
                                        font.weight: Font.DemiBold
                                        elide: Text.ElideRight
                                    }

                                    Row {
                                        spacing: 14
                                        Repeater {
                                            model: [
                                                "system-file-manager",
                                                "utilities-terminal",
                                                "firefox",
                                                "preferences-system",
                                                "network-wireless-signal-excellent",
                                                "audio-volume-high"
                                            ]
                                            delegate: AppIcon {
                                                required property string modelData
                                                iconName: modelData
                                                size: 28
                                            }
                                        }
                                    }
                                }
                            }

                            // Color Theme (Dark / Light)
                            Rectangle {
                                width: parent.width
                                implicitHeight: colorModeCol.implicitHeight + 24
                                radius: Theme.radiusMd
                                color: Theme.bgCard
                                border.width: 1
                                border.color: Theme.borderSubtle

                                Column {
                                    id: colorModeCol
                                    anchors.fill: parent
                                    anchors.margins: 14
                                    spacing: 10

                                    Column {
                                        width: parent.width
                                        spacing: 2
                                        Text {
                                            text: "Color Theme"
                                            color: Theme.textPrimary
                                            font.family: Theme.fontFamily
                                            font.pixelSize: Theme.fontMd
                                            font.weight: Font.Medium
                                        }
                                        Text {
                                            text: "Coordinated surface palette across widgets, dock, and panels"
                                            color: Theme.textMuted
                                            font.family: Theme.fontFamily
                                            font.pixelSize: Theme.fontXs
                                        }
                                    }

                                    SegmentedControl {
                                        width: parent.width
                                        currentValue: configService.colorMode
                                        options: [
                                            { value: "dark", label: "Dark" },
                                            { value: "light", label: "Light" }
                                        ]
                                        onSelected: (v) => configService.colorMode = v
                                    }
                                }
                            }

                            // Font family
                            Rectangle {
                                width: parent.width
                                implicitHeight: Theme.touchMode ? 72 : 60
                                radius: Theme.radiusMd
                                color: Theme.bgCard
                                border.width: 1
                                border.color: Theme.borderSubtle

                                Row {
                                    anchors.fill: parent
                                    anchors.leftMargin: 14
                                    anchors.rightMargin: 14
                                    spacing: 12

                                    Column {
                                        width: parent.width - 244
                                        anchors.verticalCenter: parent.verticalCenter
                                        Text {
                                            text: "System Font Family"
                                            color: Theme.textPrimary
                                            font.family: Theme.fontFamily
                                            font.pixelSize: Theme.fontMd
                                            font.weight: Font.Medium
                                        }
                                        Text {
                                            text: "Applied live across shell UI and widgets"
                                            color: Theme.textMuted
                                            font.family: Theme.fontFamily
                                            font.pixelSize: Theme.fontXs
                                        }
                                    }

                                    SettingDropdown {
                                        width: 232
                                        anchors.verticalCenter: parent.verticalCenter
                                        model: settingsWin.detectedFonts
                                        currentIndex: Math.max(0, settingsWin.detectedFonts.indexOf(configService.fontFamily))
                                        onActivated: (idx) => {
                                            if (idx >= 0 && idx < settingsWin.detectedFonts.length) {
                                                configService.fontFamily = settingsWin.detectedFonts[idx]
                                            }
                                        }
                                    }
                                }
                            }

                            // Font size & Font scaling
                            Rectangle {
                                width: parent.width
                                implicitHeight: fontSlidersCol.implicitHeight + 24
                                radius: Theme.radiusMd
                                color: Theme.bgCard
                                border.width: 1
                                border.color: Theme.borderSubtle

                                Column {
                                    id: fontSlidersCol
                                    anchors.fill: parent
                                    anchors.margins: 14
                                    spacing: 12

                                    Column {
                                        width: parent.width
                                        spacing: 4
                                        Row {
                                            width: parent.width
                                            Text {
                                                text: "UI Font Size"
                                                color: Theme.textPrimary
                                                font.family: Theme.fontFamily
                                                font.pixelSize: Theme.fontMd
                                                font.weight: Font.Medium
                                                width: parent.width - 60
                                            }
                                            Text {
                                                text: configService.fontSize + " px"
                                                color: Theme.primary
                                                font.family: Theme.fontFamily
                                                font.pixelSize: Theme.fontSm
                                                font.weight: Font.DemiBold
                                                horizontalAlignment: Text.AlignRight
                                                width: 60
                                            }
                                        }
                                        StyledSlider {
                                            width: parent.width
                                            showReadout: false
                                            from: 10
                                            to: 20
                                            stepSize: 1
                                            value: configService.fontSize
                                            onUserMoved: (v) => configService.fontSize = Math.round(v)
                                        }
                                    }

                                    Column {
                                        width: parent.width
                                        spacing: 4
                                        Row {
                                            width: parent.width
                                            Text {
                                                text: "Font Scaling"
                                                color: Theme.textPrimary
                                                font.family: Theme.fontFamily
                                                font.pixelSize: Theme.fontMd
                                                font.weight: Font.Medium
                                                width: parent.width - 60
                                            }
                                            Text {
                                                text: Math.round(configService.fontScale * 100) + "%"
                                                color: Theme.primary
                                                font.family: Theme.fontFamily
                                                font.pixelSize: Theme.fontSm
                                                font.weight: Font.DemiBold
                                                horizontalAlignment: Text.AlignRight
                                                width: 60
                                            }
                                        }
                                        StyledSlider {
                                            width: parent.width
                                            showReadout: false
                                            from: 0.8
                                            to: 1.5
                                            stepSize: 0.05
                                            value: configService.fontScale
                                            onUserMoved: (v) => configService.fontScale = v
                                        }
                                    }
                                }
                            }

                            // Icon Theme
                            Rectangle {
                                width: parent.width
                                implicitHeight: Theme.touchMode ? 72 : 62
                                radius: Theme.radiusMd
                                color: Theme.bgCard
                                border.width: 1
                                border.color: Theme.borderSubtle

                                Row {
                                    anchors.fill: parent
                                    anchors.leftMargin: 14
                                    anchors.rightMargin: 14
                                    spacing: 12

                                    Column {
                                        width: parent.width - 244
                                        anchors.verticalCenter: parent.verticalCenter
                                        Text {
                                            text: "Icon Theme"
                                            color: Theme.textPrimary
                                            font.family: Theme.fontFamily
                                            font.pixelSize: Theme.fontMd
                                            font.weight: Font.Medium
                                        }
                                        Text {
                                            text: "Active: " + configService.resolveEffectiveIconTheme() + " (auto-detects Papirus variants)"
                                            color: Theme.textMuted
                                            font.family: Theme.fontFamily
                                            font.pixelSize: Theme.fontXs
                                            elide: Text.ElideRight
                                            width: parent.width
                                        }
                                    }

                                    SettingDropdown {
                                        width: 232
                                        anchors.verticalCenter: parent.verticalCenter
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
                                }
                            }

                            // Accent color swatches
                            Rectangle {
                                width: parent.width
                                implicitHeight: Theme.touchMode ? 64 : 56
                                radius: Theme.radiusMd
                                color: Theme.bgCard
                                border.width: 1
                                border.color: Theme.borderSubtle

                                Row {
                                    anchors.fill: parent
                                    anchors.leftMargin: 14
                                    anchors.rightMargin: 14
                                    spacing: 12

                                    Text {
                                        text: "Accent Color"
                                        color: Theme.textPrimary
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontMd
                                        font.weight: Font.Medium
                                        anchors.verticalCenter: parent.verticalCenter
                                        width: parent.width - 232
                                    }

                                    Row {
                                        spacing: 10
                                        anchors.verticalCenter: parent.verticalCenter

                                        Repeater {
                                            model: settingsWin.accentPalette
                                            delegate: Rectangle {
                                                required property string modelData
                                                readonly property bool selected: configService.accentColor.toLowerCase() === modelData.toLowerCase()
                                                width: Theme.touchMode ? 36 : 28
                                                height: width
                                                radius: width / 2
                                                color: modelData
                                                border.width: selected ? 2.5 : 1
                                                border.color: selected ? Theme.textPrimary : Theme.borderStrong
                                                scale: swatchMouse.pressed ? Theme.pressScale : 1.0

                                                Behavior on scale { NumberAnimation { duration: Theme.animInstant } }

                                                MouseArea {
                                                    id: swatchMouse
                                                    anchors.fill: parent
                                                    anchors.margins: -4
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked: configService.accentColor = modelData
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        // ==========================
                        // PAGE 2: BOTTOM PANEL
                        // ==========================
                        Column {
                            visible: settingsWin.activeSection === "panel"
                            width: parent.width
                            spacing: 14

                            Row {
                                width: parent.width
                                Column {
                                    width: parent.width - 130
                                    spacing: 2
                                    Text {
                                        text: "Bottom Panel"
                                        color: Theme.textPrimary
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontXl
                                        font.weight: Font.DemiBold
                                    }
                                    Text {
                                        text: "Visibility, floating dock dimensions, alignment, and behavior."
                                        color: Theme.textSecondary
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontSm
                                    }
                                }
                                ActionButton {
                                    text: "Reset Defaults"
                                    anchors.verticalCenter: parent.verticalCenter
                                    onClicked: configService.resetPanelDefaults()
                                }
                            }

                            // Live miniature panel preview
                            Rectangle {
                                width: parent.width
                                height: 78
                                radius: Theme.radiusLg
                                color: Theme.bgDesktopTop
                                border.width: 1
                                border.color: Theme.borderSubtle
                                clip: true

                                Rectangle {
                                    width: configService.panelFloating
                                        ? Math.max(120, Math.min(parent.width - configService.panelHorizontalMargin * 0.8, parent.width * (configService.panelWidthPercent / 100.0)))
                                        : parent.width
                                    height: Math.max(20, Math.round(configService.panelHeight * 0.56))
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    anchors.bottom: parent.bottom
                                    anchors.bottomMargin: configService.panelFloating ? Math.round(configService.panelBottomMargin * 0.6) : 0
                                    radius: configService.panelFloating ? Math.round(configService.panelCornerRadius * 0.6) : 0
                                    color: Theme.bgPanel
                                    border.width: configService.panelFloating ? 1 : 0
                                    border.color: Theme.borderStrong

                                    Row {
                                        anchors.verticalCenter: parent.verticalCenter
                                        anchors.horizontalCenter: configService.panelIconAlignment === "center" ? parent.horizontalCenter : undefined
                                        anchors.left: configService.panelIconAlignment === "left" ? parent.left : undefined
                                        anchors.leftMargin: 10
                                        spacing: 6

                                        Rectangle { width: 14; height: 14; radius: 4; color: Theme.primary }
                                        Rectangle { visible: configService.panelShowPinnedApps; width: 14; height: 14; radius: 3; color: Theme.bgTrack }
                                        Rectangle { visible: configService.panelShowPinnedApps; width: 14; height: 14; radius: 3; color: Theme.bgTrack }
                                        Rectangle {
                                            visible: configService.panelShowRunningApps
                                            width: 44; height: 14; radius: 3; color: Theme.dockChipActive
                                            Rectangle {
                                                visible: configService.panelShowActiveIndicator
                                                anchors.bottom: parent.bottom
                                                anchors.horizontalCenter: parent.horizontalCenter
                                                width: 16; height: 2; radius: 1; color: Theme.primary
                                            }
                                        }
                                    }

                                    Behavior on width { NumberAnimation { duration: Theme.animDock; easing.type: Theme.easeOut } }
                                    Behavior on height { NumberAnimation { duration: Theme.animFast; easing.type: Theme.easeOut } }
                                    Behavior on radius { NumberAnimation { duration: Theme.animFast; easing.type: Theme.easeOut } }
                                    Behavior on anchors.bottomMargin { NumberAnimation { duration: Theme.animFast; easing.type: Theme.easeOut } }
                                }
                            }

                            // Visibility Mode
                            Rectangle {
                                width: parent.width
                                implicitHeight: visCol.implicitHeight + 24
                                radius: Theme.radiusMd
                                color: Theme.bgCard
                                border.width: 1
                                border.color: Theme.borderSubtle

                                Column {
                                    id: visCol
                                    anchors.fill: parent
                                    anchors.margins: 12
                                    spacing: 10

                                    Text {
                                        text: "Panel Visibility"
                                        color: Theme.textPrimary
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontMd
                                        font.weight: Font.Medium
                                    }

                                    SegmentedControl {
                                        width: parent.width
                                        currentValue: configService.panelVisibility
                                        options: [
                                            { value: "always", label: "Always Show" },
                                            { value: "auto", label: "Auto Hide" },
                                            { value: "intelligent", label: "Intelligent" },
                                            { value: "never", label: "Never Show" }
                                        ]
                                        onSelected: (v) => configService.panelVisibility = v
                                    }

                                    Text {
                                        width: parent.width
                                        color: Theme.textMuted
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontXs
                                        wrapMode: Text.Wrap
                                        text: {
                                            if (configService.panelVisibility === "auto") return "Dock slides away automatically; move pointer or swipe up at the bottom edge to reveal."
                                            if (configService.panelVisibility === "intelligent") return "Hides when no application windows are open; shows automatically when at least one app window is open (" + windowManager.openAppWindowCount + " open now)."
                                            if (configService.panelVisibility === "never") return "Keeps the bottom panel completely hidden. Use shortcuts, Command Palette, or long-press desktop."
                                            return "Dock stays visible at the bottom edge and reserves workspace height."
                                        }
                                    }
                                }
                            }

                            // Dimensions Card
                            Rectangle {
                                width: parent.width
                                implicitHeight: dimCol.implicitHeight + 28
                                radius: Theme.radiusMd
                                color: Theme.bgCard
                                border.width: 1
                                border.color: Theme.borderSubtle

                                Column {
                                    id: dimCol
                                    anchors.fill: parent
                                    anchors.margins: 14
                                    spacing: 12

                                    Row {
                                        width: parent.width
                                        Column {
                                            width: parent.width - 64
                                            Text { text: "Floating Dock Style"; color: Theme.textPrimary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontMd; font.weight: Font.Medium }
                                            Text { text: "Detach from screen edges with rounded corners & margins"; color: Theme.textMuted; font.family: Theme.fontFamily; font.pixelSize: Theme.fontXs }
                                        }
                                        SettingSwitch {
                                            anchors.verticalCenter: parent.verticalCenter
                                            checked: configService.panelFloating
                                            onToggled: (v) => configService.panelFloating = v
                                        }
                                    }

                                    // Height
                                    Column {
                                        width: parent.width
                                        spacing: 2
                                        Row {
                                            width: parent.width
                                            Text { text: "Panel Height / Thickness"; color: Theme.textPrimary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontSm; width: parent.width - 60 }
                                            Text { text: configService.panelHeight + " px"; color: Theme.primary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontXs; font.weight: Font.DemiBold; horizontalAlignment: Text.AlignRight; width: 60 }
                                        }
                                        StyledSlider { width: parent.width; showReadout: false; from: 36; to: 84; stepSize: 2; value: configService.panelHeight; onUserMoved: (v) => configService.panelHeight = Math.round(v) }
                                    }

                                    // Width
                                    Column {
                                        width: parent.width
                                        spacing: 2
                                        Row {
                                            width: parent.width
                                            Text { text: "Panel Width"; color: Theme.textPrimary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontSm; width: parent.width - 60 }
                                            Text { text: configService.panelWidthPercent + "%"; color: Theme.primary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontXs; font.weight: Font.DemiBold; horizontalAlignment: Text.AlignRight; width: 60 }
                                        }
                                        StyledSlider { width: parent.width; showReadout: false; from: 40; to: 100; stepSize: 2; value: configService.panelWidthPercent; onUserMoved: (v) => configService.panelWidthPercent = Math.round(v) }
                                    }

                                    // Horizontal Margin
                                    Column {
                                        width: parent.width
                                        spacing: 2
                                        opacity: configService.panelFloating || configService.panelWidthPercent < 100 ? 1.0 : 0.45
                                        Row {
                                            width: parent.width
                                            Text { text: "Horizontal Margin"; color: Theme.textPrimary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontSm; width: parent.width - 60 }
                                            Text { text: configService.panelHorizontalMargin + " px"; color: Theme.primary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontXs; font.weight: Font.DemiBold; horizontalAlignment: Text.AlignRight; width: 60 }
                                        }
                                        StyledSlider { width: parent.width; showReadout: false; from: 0; to: 48; stepSize: 2; value: configService.panelHorizontalMargin; onUserMoved: (v) => configService.panelHorizontalMargin = Math.round(v) }
                                    }

                                    // Bottom Margin
                                    Column {
                                        width: parent.width
                                        spacing: 2
                                        opacity: configService.panelFloating ? 1.0 : 0.45
                                        Row {
                                            width: parent.width
                                            Text { text: "Bottom Screen Margin"; color: Theme.textPrimary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontSm; width: parent.width - 60 }
                                            Text { text: configService.panelBottomMargin + " px"; color: Theme.primary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontXs; font.weight: Font.DemiBold; horizontalAlignment: Text.AlignRight; width: 60 }
                                        }
                                        StyledSlider { width: parent.width; showReadout: false; from: 0; to: 48; stepSize: 2; value: configService.panelBottomMargin; onUserMoved: (v) => configService.panelBottomMargin = Math.round(v) }
                                    }

                                    // Corner Radius
                                    Column {
                                        width: parent.width
                                        spacing: 2
                                        opacity: configService.panelFloating ? 1.0 : 0.45
                                        Row {
                                            width: parent.width
                                            Text { text: "Corner Radius"; color: Theme.textPrimary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontSm; width: parent.width - 60 }
                                            Text { text: configService.panelCornerRadius + " px"; color: Theme.primary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontXs; font.weight: Font.DemiBold; horizontalAlignment: Text.AlignRight; width: 60 }
                                        }
                                        StyledSlider { width: parent.width; showReadout: false; from: 0; to: 32; stepSize: 1; value: configService.panelCornerRadius; onUserMoved: (v) => configService.panelCornerRadius = Math.round(v) }
                                    }
                                }
                            }

                            // Behavior Card
                            Rectangle {
                                width: parent.width
                                implicitHeight: behCol.implicitHeight + 28
                                radius: Theme.radiusMd
                                color: Theme.bgCard
                                border.width: 1
                                border.color: Theme.borderSubtle

                                Column {
                                    id: behCol
                                    anchors.fill: parent
                                    anchors.margins: 14
                                    spacing: 12

                                    Row {
                                        width: parent.width
                                        Text { text: "Application Icon Alignment"; color: Theme.textPrimary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontSm; font.weight: Font.Medium; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 190 }
                                        SegmentedControl {
                                            width: 184
                                            currentValue: configService.panelIconAlignment
                                            options: [
                                                { value: "left", label: "Left" },
                                                { value: "center", label: "Center" }
                                            ]
                                            onSelected: (v) => configService.panelIconAlignment = v
                                        }
                                    }

                                    Row {
                                        width: parent.width
                                        Text { text: "Show Running Applications"; color: Theme.textPrimary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontSm; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 60 }
                                        SettingSwitch { checked: configService.panelShowRunningApps; onToggled: (v) => configService.panelShowRunningApps = v }
                                    }

                                    Row {
                                        width: parent.width
                                        Text { text: "Show Pinned Applications"; color: Theme.textPrimary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontSm; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 60 }
                                        SettingSwitch { checked: configService.panelShowPinnedApps; onToggled: (v) => configService.panelShowPinnedApps = v }
                                    }

                                    Row {
                                        width: parent.width
                                        Text { text: "Show Active Window Indicator"; color: Theme.textPrimary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontSm; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 60 }
                                        SettingSwitch { checked: configService.panelShowActiveIndicator; onToggled: (v) => configService.panelShowActiveIndicator = v }
                                    }

                                    Row {
                                        width: parent.width
                                        Text { text: "Show Window Title Labels"; color: Theme.textPrimary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontSm; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 60 }
                                        SettingSwitch { checked: configService.showWindowLabels; onToggled: (v) => configService.showWindowLabels = v }
                                    }

                                    Row {
                                        width: parent.width
                                        Text { text: "Enable Panel Animations"; color: Theme.textPrimary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontSm; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 60 }
                                        SettingSwitch { checked: configService.animationsEnabled; onToggled: (v) => configService.animationsEnabled = v }
                                    }
                                }
                            }
                        }

                        // ==========================
                        // PAGE 3: ANIMATIONS & MOTION
                        // ==========================
                        Column {
                            visible: settingsWin.activeSection === "animations"
                            width: parent.width
                            spacing: 14

                            Row {
                                width: parent.width
                                Column {
                                    width: parent.width - 130
                                    spacing: 2
                                    Text {
                                        text: "Animations & Motion"
                                        color: Theme.textPrimary
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontXl
                                        font.weight: Font.DemiBold
                                    }
                                    Text {
                                        text: "Fluid tablet motion tuned for stable 60 FPS on MT8183."
                                        color: Theme.textSecondary
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontSm
                                    }
                                }
                                ActionButton {
                                    text: "Reset Defaults"
                                    anchors.verticalCenter: parent.verticalCenter
                                    onClicked: configService.resetAnimationDefaults()
                                }
                            }

                            // Core Motion Card
                            Rectangle {
                                width: parent.width
                                implicitHeight: motionCol.implicitHeight + 28
                                radius: Theme.radiusMd
                                color: Theme.bgCard
                                border.width: 1
                                border.color: Theme.borderSubtle

                                Column {
                                    id: motionCol
                                    anchors.fill: parent
                                    anchors.margins: 14
                                    spacing: 14

                                    Row {
                                        width: parent.width
                                        Column {
                                            width: parent.width - 64
                                            Text { text: "Animations"; color: Theme.textPrimary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontMd; font.weight: Font.Medium }
                                            Text { text: "GPU-friendly opacity & transform transitions"; color: Theme.textMuted; font.family: Theme.fontFamily; font.pixelSize: Theme.fontXs }
                                        }
                                        SettingSwitch {
                                            anchors.verticalCenter: parent.verticalCenter
                                            checked: configService.animationsEnabled
                                            onToggled: (v) => configService.animationsEnabled = v
                                        }
                                    }

                                    Row {
                                        width: parent.width
                                        Column {
                                            width: parent.width - 64
                                            Text { text: "Reduce Motion"; color: Theme.textPrimary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontMd; font.weight: Font.Medium }
                                            Text { text: "Disables scaling, springs & dock slides globally"; color: Theme.textMuted; font.family: Theme.fontFamily; font.pixelSize: Theme.fontXs }
                                        }
                                        SettingSwitch {
                                            anchors.verticalCenter: parent.verticalCenter
                                            checked: configService.reduceMotion
                                            onToggled: (v) => configService.reduceMotion = v
                                        }
                                    }

                                    Column {
                                        width: parent.width
                                        spacing: 8
                                        opacity: Theme.motionActive ? 1.0 : 0.45
                                        Text { text: "Animation Intensity"; color: Theme.textPrimary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontMd; font.weight: Font.Medium }
                                        SegmentedControl {
                                            width: parent.width
                                            currentValue: configService.animationIntensity
                                            options: [
                                                { value: "subtle", label: "Subtle" },
                                                { value: "balanced", label: "Balanced (Default)" },
                                                { value: "expressive", label: "Expressive" }
                                            ]
                                            onSelected: (v) => configService.animationIntensity = v
                                        }
                                    }

                                    Column {
                                        width: parent.width
                                        spacing: 4
                                        opacity: Theme.motionActive ? 1.0 : 0.45
                                        Row {
                                            width: parent.width
                                            Text { text: "Animation Speed"; color: Theme.textPrimary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontMd; font.weight: Font.Medium; width: parent.width - 96 }
                                            Text {
                                                text: configService.animationSpeed.toFixed(2) + "× (" + Theme.animNormal + " ms)"
                                                color: Theme.primary
                                                font.family: Theme.fontFamily
                                                font.pixelSize: Theme.fontXs
                                                font.weight: Font.DemiBold
                                                horizontalAlignment: Text.AlignRight
                                                width: 96
                                            }
                                        }
                                        StyledSlider {
                                            width: parent.width
                                            showReadout: false
                                            from: 0.5
                                            to: 2.0
                                            stepSize: 0.1
                                            value: configService.animationSpeed
                                            onUserMoved: (v) => configService.animationSpeed = v
                                        }
                                    }
                                }
                            }

                            // Interactive Motion Preview
                            Rectangle {
                                width: parent.width
                                height: 100
                                radius: Theme.radiusLg
                                color: Theme.bgCard
                                border.width: 1
                                border.color: Theme.borderSubtle

                                Row {
                                    anchors.fill: parent
                                    anchors.leftMargin: 16
                                    anchors.rightMargin: 16
                                    spacing: 16

                                    Column {
                                        anchors.verticalCenter: parent.verticalCenter
                                        width: parent.width - 130
                                        spacing: 3
                                        Text {
                                            text: "Interactive Motion Preview"
                                            color: Theme.textPrimary
                                            font.family: Theme.fontFamily
                                            font.pixelSize: Theme.fontMd
                                            font.weight: Font.DemiBold
                                        }
                                        Text {
                                            width: parent.width
                                            text: Theme.motionActive
                                                ? "Tap Test to preview the active " + configService.animationIntensity + " easing curve & speed (" + Theme.animNormal + " ms)."
                                                : "Motion is currently disabled (0 ms instant transitions)."
                                            color: Theme.textMuted
                                            font.family: Theme.fontFamily
                                            font.pixelSize: Theme.fontXs
                                            wrapMode: Text.Wrap
                                        }
                                    }

                                    Rectangle {
                                        width: 96
                                        height: 44
                                        radius: Theme.radiusMd
                                        anchors.verticalCenter: parent.verticalCenter
                                        color: settingsWin.previewPulse ? Theme.accent : Theme.primary
                                        scale: settingsWin.previewPulse ? Theme.iconLaunchScale : (previewMouse.pressed ? Theme.pressScale : 1.0)

                                        Behavior on scale {
                                            NumberAnimation {
                                                duration: Theme.animNormal
                                                easing.type: Theme.easeSpring
                                                easing.overshoot: Theme.springOvershoot
                                            }
                                        }
                                        Behavior on color {
                                            ColorAnimation { duration: Theme.animFast }
                                        }

                                        Text {
                                            anchors.centerIn: parent
                                            text: "Test"
                                            color: Theme.textOnPrimary
                                            font.family: Theme.fontFamily
                                            font.pixelSize: Theme.fontSm
                                            font.weight: Font.DemiBold
                                        }

                                        MouseArea {
                                            id: previewMouse
                                            anchors.fill: parent
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: {
                                                settingsWin.previewPulse = !settingsWin.previewPulse
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        // ==========================
                        // PAGE 4: DISPLAY & TABLET
                        // ==========================
                        Column {
                            visible: settingsWin.activeSection === "display"
                            width: parent.width
                            spacing: 14

                            Column {
                                width: parent.width
                                spacing: 2
                                Text {
                                    text: "Display & Tablet"
                                    color: Theme.textPrimary
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.fontXl
                                    font.weight: Font.DemiBold
                                }
                                Text {
                                    text: "Touch ergonomics, rotation, on-screen keyboard, and desktop widgets."
                                    color: Theme.textSecondary
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.fontSm
                                }
                            }

                            Rectangle {
                                width: parent.width
                                implicitHeight: tabletCol.implicitHeight + 28
                                radius: Theme.radiusMd
                                color: Theme.bgCard
                                border.width: 1
                                border.color: Theme.borderSubtle

                                Column {
                                    id: tabletCol
                                    anchors.fill: parent
                                    anchors.margins: 14
                                    spacing: 14

                                    Row {
                                        width: parent.width
                                        Text { text: "Touch Mode (Larger Hit Targets)"; color: Theme.textPrimary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontSm; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 60 }
                                        SettingSwitch { checked: configService.touchMode; onToggled: (v) => configService.touchMode = v }
                                    }

                                    Row {
                                        width: parent.width
                                        Text { text: "24-Hour Clock"; color: Theme.textPrimary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontSm; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 60 }
                                        SettingSwitch { checked: configService.use24HourClock; onToggled: (v) => configService.use24HourClock = v }
                                    }

                                    Row {
                                        width: parent.width
                                        Text { text: "Desktop Widgets"; color: Theme.textPrimary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontSm; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 60 }
                                        SettingSwitch { checked: configService.showWidgets; onToggled: (v) => configService.showWidgets = v }
                                    }

                                    Row {
                                        width: parent.width
                                        Text { text: "Calendar Widget"; color: Theme.textPrimary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontSm; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 60 }
                                        SettingSwitch { checked: configService.isWidgetEnabled("calendar"); onToggled: (v) => configService.setWidgetEnabled("calendar", v) }
                                    }

                                    Row {
                                        width: parent.width
                                        Text { text: "Widget Grid Alignment"; color: Theme.textPrimary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontSm; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 140 }
                                        ActionButton {
                                            text: "Reset Grid"
                                            implicitHeight: 34
                                            horizontalPadding: 14
                                            onClicked: configService.resetWidgetLayout()
                                        }
                                    }

                                    Row {
                                        width: parent.width
                                        Text { text: "Auto-Rotate (iio-sensor-proxy)"; color: Theme.textPrimary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontSm; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 60 }
                                        SettingSwitch {
                                            enabledControl: displayService.sensorAvailable
                                            checked: displayService.autoRotate
                                            onToggled: (v) => {
                                                displayService.setAutoRotate(v)
                                                configService.autoRotate = v
                                            }
                                        }
                                    }

                                    Column {
                                        width: parent.width
                                        spacing: 8
                                        Text { text: "Screen Rotation"; color: Theme.textPrimary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontSm; font.weight: Font.Medium }
                                        SegmentedControl {
                                            width: parent.width
                                            currentValue: displayService.rotation
                                            options: [
                                                { value: "normal", label: "0°" },
                                                { value: "right", label: "90°" },
                                                { value: "inverted", label: "180°" },
                                                { value: "left", label: "270°" }
                                            ]
                                            onSelected: (v) => displayService.setRotation(v)
                                        }
                                    }
                                }
                            }
                        }

                        // ==========================
                        // PAGE 5: WEATHER
                        // ==========================
                        Column {
                            visible: settingsWin.activeSection === "weather"
                            width: parent.width
                            spacing: 14

                            Column {
                                width: parent.width
                                spacing: 2
                                Text {
                                    text: "Weather"
                                    color: Theme.textPrimary
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.fontXl
                                    font.weight: Font.DemiBold
                                }
                                Text {
                                    text: "Open-Meteo forecasts with offline caching and animated icons."
                                    color: Theme.textSecondary
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.fontSm
                                }
                            }

                            // Active weather preview & manual refresh card
                            Rectangle {
                                width: parent.width
                                implicitHeight: weatherStatusCol.implicitHeight + 28
                                radius: Theme.radiusMd
                                color: Theme.bgCard
                                border.width: 1
                                border.color: Theme.borderSubtle

                                Column {
                                    id: weatherStatusCol
                                    anchors.fill: parent
                                    anchors.margins: 14
                                    spacing: 12

                                    Row {
                                        width: parent.width
                                        spacing: 12

                                        WeatherIcon {
                                            condition: weatherService.hasData ? weatherService.conditionCategory : "partly-cloudy"
                                            size: 54
                                            active: settingsWin.visible && settingsWin.activeSection === "weather"
                                            anchors.verticalCenter: parent.verticalCenter
                                        }

                                        Column {
                                            anchors.verticalCenter: parent.verticalCenter
                                            width: Math.max(80, parent.width - 66 - weatherBtnRow.implicitWidth - 12)
                                            spacing: 2

                                            Text {
                                                width: parent.width
                                                text: weatherService.hasLocation
                                                    ? (weatherService.city + (weatherService.country.length > 0 ? ", " + weatherService.country : ""))
                                                    : "No city selected"
                                                color: Theme.textPrimary
                                                font.family: Theme.fontFamily
                                                font.pixelSize: Theme.fontMd
                                                font.weight: Font.DemiBold
                                                elide: Text.ElideRight
                                            }

                                            Text {
                                                width: parent.width
                                                text: {
                                                    if (!weatherService.hasLocation) return "Search below to pick your location."
                                                    if (weatherService.loading && !weatherService.hasData) return "Fetching forecast…"
                                                    if (weatherService.hasData) {
                                                        const unitChar = weatherService.unit === "F" ? "°F" : "°C"
                                                        return weatherService.displayTemperature + unitChar + " • " + weatherService.conditionLabel
                                                            + (weatherService.lastUpdatedText.length > 0 ? " (updated " + weatherService.lastUpdatedText + ")" : "")
                                                    }
                                                    return weatherService.lastError.length > 0 ? weatherService.lastError : "Waiting for weather data."
                                                }
                                                color: Theme.textSecondary
                                                font.family: Theme.fontFamily
                                                font.pixelSize: Theme.fontXs
                                                elide: Text.ElideRight
                                            }

                                            Text {
                                                visible: weatherService.hasLocation && weatherService.lastError.length > 0 && weatherService.hasData
                                                width: parent.width
                                                text: weatherService.lastError + " — showing cached forecast"
                                                color: Theme.warning
                                                font.family: Theme.fontFamily
                                                font.pixelSize: Theme.fontXs
                                                elide: Text.ElideRight
                                            }
                                        }

                                        Row {
                                            id: weatherBtnRow
                                            anchors.verticalCenter: parent.verticalCenter
                                            spacing: 6

                                            ActionButton {
                                                visible: weatherService.hasLocation
                                                text: weatherService.loading ? "…" : "Refresh"
                                                iconName: "view-refresh"
                                                iconSize: Theme.iconSm
                                                implicitHeight: Theme.controlHeight
                                                onClicked: weatherService.refresh(true)
                                            }

                                            ActionButton {
                                                visible: weatherService.hasLocation
                                                text: "Clear"
                                                implicitHeight: Theme.controlHeight
                                                onClicked: configService.clearWeatherLocation()
                                            }
                                        }
                                    }
                                }
                            }

                            // City search card
                            Rectangle {
                                width: parent.width
                                implicitHeight: citySearchCol.implicitHeight + 28
                                radius: Theme.radiusMd
                                color: Theme.bgCard
                                border.width: 1
                                border.color: Theme.borderSubtle

                                Column {
                                    id: citySearchCol
                                    anchors.fill: parent
                                    anchors.margins: 14
                                    spacing: 10

                                    Text {
                                        text: "Location Search"
                                        color: Theme.textPrimary
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontSm
                                        font.weight: Font.Medium
                                    }

                                    Row {
                                        width: parent.width
                                        spacing: 8

                                        Rectangle {
                                            width: parent.width - searchBtn.width - 8
                                            height: Theme.controlHeight
                                            radius: Theme.radiusMd
                                            color: Theme.bgCardStrong
                                            border.width: 1
                                            border.color: cityInput.activeFocus ? Theme.primary : Theme.borderSubtle

                                            TextInput {
                                                id: cityInput
                                                anchors.fill: parent
                                                anchors.leftMargin: 12
                                                anchors.rightMargin: 12
                                                verticalAlignment: TextInput.AlignVCenter
                                                color: Theme.textPrimary
                                                font.family: Theme.fontFamily
                                                font.pixelSize: Theme.fontSm
                                                selectByMouse: true
                                                onAccepted: weatherService.searchCities(text)

                                                Text {
                                                    visible: parent.text.length === 0
                                                    text: "Search city (e.g. London, Tokyo, Montreal)…"
                                                    color: Theme.textMuted
                                                    font: parent.font
                                                    anchors.verticalCenter: parent.verticalCenter
                                                }
                                            }
                                        }

                                        ActionButton {
                                            id: searchBtn
                                            text: weatherService.searching ? "…" : "Search"
                                            active: true
                                            implicitWidth: 94
                                            implicitHeight: Theme.controlHeight
                                            onClicked: weatherService.searchCities(cityInput.text)
                                        }
                                    }

                                    Text {
                                        visible: weatherService.searchError.length > 0
                                        text: weatherService.searchError
                                        color: Theme.warning
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontXs
                                    }

                                    // Search results
                                    Column {
                                        visible: weatherService.searchResults.length > 0
                                        width: parent.width
                                        spacing: 4

                                        Repeater {
                                            model: weatherService.searchResults
                                            delegate: Rectangle {
                                                required property var modelData
                                                width: parent.width
                                                height: Theme.rowHeight
                                                radius: Theme.radiusMd
                                                color: resMouse.containsMouse ? Theme.primarySoft : Theme.bgCard
                                                border.width: 1
                                                border.color: resMouse.containsMouse ? Theme.primaryBorder : Theme.borderSubtle

                                                Row {
                                                    anchors.fill: parent
                                                    anchors.leftMargin: 12
                                                    anchors.rightMargin: 12
                                                    spacing: 8

                                                    Text {
                                                        text: modelData.displayName || modelData.name
                                                        color: Theme.textPrimary
                                                        font.family: Theme.fontFamily
                                                        font.pixelSize: Theme.fontSm
                                                        font.weight: Font.Medium
                                                        elide: Text.ElideRight
                                                        width: parent.width - 110
                                                        anchors.verticalCenter: parent.verticalCenter
                                                    }

                                                    Text {
                                                        text: Number(modelData.latitude).toFixed(2) + ", " + Number(modelData.longitude).toFixed(2)
                                                        color: Theme.textMuted
                                                        font.family: Theme.fontFamily
                                                        font.pixelSize: Theme.fontXs
                                                        horizontalAlignment: Text.AlignRight
                                                        width: 102
                                                        anchors.verticalCenter: parent.verticalCenter
                                                    }
                                                }

                                                MouseArea {
                                                    id: resMouse
                                                    anchors.fill: parent
                                                    hoverEnabled: true
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked: {
                                                        configService.setWeatherLocation(
                                                            modelData.name,
                                                            modelData.country || "",
                                                            Number(modelData.latitude),
                                                            Number(modelData.longitude)
                                                        )
                                                        weatherService.clearSearchResults()
                                                        cityInput.text = ""
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }
                            }

                            // Widget preferences card
                            Rectangle {
                                width: parent.width
                                implicitHeight: weatherPrefsCol.implicitHeight + 28
                                radius: Theme.radiusMd
                                color: Theme.bgCard
                                border.width: 1
                                border.color: Theme.borderSubtle

                                Column {
                                    id: weatherPrefsCol
                                    anchors.fill: parent
                                    anchors.margins: 14
                                    spacing: 14

                                    Row {
                                        width: parent.width
                                        Text { text: "Enable Weather Widget"; color: Theme.textPrimary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontSm; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 60 }
                                        SettingSwitch {
                                            checked: configService.isWidgetEnabled("weather")
                                            onToggled: (v) => configService.setWidgetEnabled("weather", v)
                                        }
                                    }

                                    Row {
                                        width: parent.width
                                        Text { text: "Show Daily High / Low"; color: Theme.textPrimary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontSm; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 60 }
                                        SettingSwitch {
                                            checked: configService.weatherShowHighLow
                                            onToggled: (v) => configService.weatherShowHighLow = v
                                        }
                                    }

                                    Column {
                                        width: parent.width
                                        spacing: 8
                                        Text { text: "Temperature Unit"; color: Theme.textPrimary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontSm; font.weight: Font.Medium }
                                        SegmentedControl {
                                            width: parent.width
                                            currentValue: configService.weatherUnit
                                            options: [
                                                { value: "C", label: "Celsius (°C)" },
                                                { value: "F", label: "Fahrenheit (°F)" }
                                            ]
                                            onSelected: (v) => configService.weatherUnit = v
                                        }
                                    }

                                    Column {
                                        width: parent.width
                                        spacing: 8
                                        Text { text: "Auto-Refresh Interval"; color: Theme.textPrimary; font.family: Theme.fontFamily; font.pixelSize: Theme.fontSm; font.weight: Font.Medium }
                                        SegmentedControl {
                                            width: parent.width
                                            currentValue: String(configService.weatherRefreshMinutes)
                                            options: [
                                                { value: "15", label: "15 min" },
                                                { value: "30", label: "30 min" },
                                                { value: "60", label: "1 hour" },
                                                { value: "120", label: "2 hours" }
                                            ]
                                            onSelected: (v) => configService.weatherRefreshMinutes = Number(v)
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
