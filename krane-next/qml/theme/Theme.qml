pragma Singleton
import QtQuick

QtObject {
    // =========================================================================
    // Unified Material Geometric Design System (Black / White / Gray / Red)
    // Strictly flat, crisp contrast, zero drop shadows, ARM/Mali-G72 friendly.
    // =========================================================================
    property string colorMode: "light" // "light" | "dark"
    readonly property bool isLight: colorMode === "light"

    // Desktop canvas (calm flat neutral tone)
    readonly property color bgDesktopTop: isLight ? "#EFEFF1" : "#0E0E10"
    readonly property color bgDesktopMid: isLight ? "#EBEBEE" : "#0E0E10"
    readonly property color bgDesktopBottom: isLight ? "#E6E6EA" : "#0C0C0E"

    // Primary shell surfaces (Dock, Sidebar, Popovers, Settings)
    readonly property color bgPanel: isLight ? "#F2FFFFFF" : "#F2141416"
    readonly property color bgPanelOpaque: isLight ? "#FFFFFF" : "#141416"
    readonly property color bgSurface: isLight ? "#FFFFFF" : "#18181B"
    readonly property color bgSurfaceSolid: isLight ? "#FFFFFF" : "#18181B"
    readonly property color bgSurfaceElevated: isLight ? "#FFFFFF" : "#202024"
    readonly property color bgSurfaceHover: isLight ? "#EFEFF2" : "#27272B"
    readonly property color bgSurfacePressed: isLight ? "#E2E2E7" : "#323238"
    readonly property color bgSidebar: isLight ? "#F7F7F8" : "#121214"

    // Harmonized card, control, and track hierarchy (strictly flat tonal contrast)
    readonly property color bgCard: isLight ? "#F5F5F7" : "#202024"
    readonly property color bgCardStrong: isLight ? "#EAEAEF" : "#2A2A2F"
    readonly property color bgControl: isLight ? "#EFEFF2" : "#252529"
    readonly property color bgTrack: isLight ? "#DCDCE2" : "#323238"
    readonly property color bgTileInactive: isLight ? "#F2F2F5" : "#222226"
    readonly property color bgTileDisabled: isLight ? "#E8E8EC" : "#1C1C1F"
    readonly property color bgBadgeNeutral: isLight ? "#E4E4E9" : "#2E2E34"

    // Dock window chip states
    readonly property color dockChipIdle: isLight ? "#F2F2F5" : "#222226"
    readonly property color dockChipActive: isLight ? "#E5E5EA" : "#303036"
    readonly property color dockChipOccupied: isLight ? "#E8E8EE" : "#28282E"
    readonly property color dockChipEmpty: isLight ? "#F2F2F5" : "#1E1E22"

    // Unified flat Desktop Widget surface across ALL widgets (zero drop shadow)
    readonly property color bgWidget: isLight ? "#FFFFFF" : "#18181B"
    readonly property color bgWidgetOpaque: isLight ? "#FFFFFF" : "#18181B"

    // Flat secondary sheets (Programs drawer / sheets)
    readonly property color glassSheet: isLight ? "#F7F7F8" : "#121214"
    readonly property color glassSheenTop: "transparent"
    readonly property color glassPill: isLight ? "#EFEFF2" : "#222226"
    readonly property color glassTile: isLight ? "#FFFFFF" : "#1B1B1F"
    readonly property color glassTileHover: isLight ? "#F1F1F4" : "#26262B"
    readonly property color glassRimInner: isLight ? "#E2E2E7" : "#27272B"
    readonly property color glassRimBottom: "transparent"
    readonly property color glassCaptionBand: isLight ? "#FFFFFF" : "#18181B"

    // Hairline borders only; shadows disabled per flat Material geometric system
    readonly property color borderSubtle: isLight ? "#E2E2E7" : "#27272B"
    readonly property color borderStrong: isLight ? "#CECED6" : "#38383E"
    readonly property color borderTopHighlight: "transparent"
    readonly property color shadowSoft: "transparent"
    readonly property color shadowStrong: "transparent"

    // Dynamic accent (restrained red default) & semantic colors
    property color primary: "#D32F2F"
    readonly property color primarySoft: Qt.rgba(primary.r, primary.g, primary.b, isLight ? 0.11 : 0.18)
    readonly property color primaryBorder: Qt.rgba(primary.r, primary.g, primary.b, isLight ? 0.35 : 0.45)
    readonly property color primaryHover: Qt.lighter(primary, isLight ? 1.08 : 1.12)
    readonly property color accent: isLight ? "#18181B" : "#FAFAFA"
    readonly property color accentTintSoft: isLight ? "#1218181B" : "#1AFFFFFF"
    readonly property color weatherAccent: primary
    readonly property color weatherTintSoft: primarySoft

    // High-contrast ink tokens
    readonly property color textPrimary: isLight ? "#111113" : "#FAFAFA"
    readonly property color textSecondary: isLight ? "#52525B" : "#A1A1AA"
    readonly property color textMuted: isLight ? "#71717A" : "#787882"
    readonly property color textOnPrimary: "#FFFFFF"
    readonly property color textOnPrimarySubtle: "#E6FFFFFF"

    // Semantic status tokens (restrained Material red/amber/green)
    readonly property color danger: isLight ? "#D32F2F" : "#EF5350"
    readonly property color dangerSoft: Qt.rgba(danger.r, danger.g, danger.b, isLight ? 0.12 : 0.20)
    readonly property color dangerHover: Qt.rgba(danger.r, danger.g, danger.b, isLight ? 0.18 : 0.26)
    readonly property color dangerPressed: Qt.rgba(danger.r, danger.g, danger.b, isLight ? 0.26 : 0.34)

    readonly property color warning: isLight ? "#B45309" : "#F59E0B"
    readonly property color warningSoft: Qt.rgba(warning.r, warning.g, warning.b, isLight ? 0.12 : 0.20)

    readonly property color success: isLight ? "#15803D" : "#4ADE80"
    readonly property color successSoft: Qt.rgba(success.r, success.g, success.b, isLight ? 0.12 : 0.20)

    // Monochrome contrast surface tokens for hero tiles (Material black/white contrast)
    readonly property color tileContrastBg: isLight ? "#111113" : "#FAFAFA"
    readonly property color tileContrastText: isLight ? "#FFFFFF" : "#111113"
    readonly property color tileContrastSub: isLight ? "#B4B4BC" : "#52525B"

    // =========================================================================
    // Unified Tablet Sizing System — 10.1" FHD (1920x1200)
    // =========================================================================
    property bool touchMode: true

    // Clean geometric corner radii
    readonly property int radiusSm: 8
    readonly property int radiusMd: 12
    readonly property int radiusLg: 16
    readonly property int radiusXl: 20

    // Consistent spacing rhythm
    readonly property int spaceXs: 6
    readonly property int spaceSm: 10
    readonly property int spaceMd: 14
    readonly property int spaceLg: 18
    readonly property int spaceXl: 24

    // Unified Modular Desktop Widget Tile Grid (Small 1x1, Medium 2x1, Large 2x2)
    readonly property int widgetGap: 16
    readonly property int widgetMargin: 24
    readonly property int widgetPadding: 16
    readonly property int widgetRadius: 20

    readonly property int tileSmallW: 156
    readonly property int tileSmallH: 156
    readonly property int tileMediumW: tileSmallW * 2 + widgetGap   // 328
    readonly property int tileMediumH: tileSmallH                   // 156
    readonly property int tileLargeW: tileSmallW * 2 + widgetGap    // 328
    readonly property int tileLargeH: tileSmallH * 2 + widgetGap    // 328

    function widgetWidthForSize(sizeKey) {
        if (sizeKey === "small") return tileSmallW
        if (sizeKey === "large") return tileLargeW
        return tileMediumW
    }
    function widgetHeightForSize(sizeKey) {
        if (sizeKey === "large") return tileLargeH
        return tileMediumH
    }

    // Legacy aliases preserved for compatibility
    readonly property int widgetWidth: tileMediumW
    readonly property int widgetHeight: tileMediumH
    readonly property int widgetMinWidth: 148
    readonly property int widgetMaxWidth: 480
    readonly property int widgetMinHeight: 140
    readonly property int widgetMaxHeight: 400

    // Touch-friendly hit targets (44-48 logical px in touch mode)
    readonly property int touchTarget: touchMode ? 46 : 36
    readonly property int controlHeight: touchMode ? 44 : 36
    readonly property int rowHeight: touchMode ? 48 : 38
    readonly property int toolbarHeight: touchMode ? 52 : 44

    // Consistent icon proportions
    readonly property int iconSm: touchMode ? 18 : 16
    readonly property int iconMd: touchMode ? 22 : 18
    readonly property int iconLg: touchMode ? 26 : 22
    readonly property int iconDock: touchMode ? 28 : 24
    readonly property int iconTile: touchMode ? 22 : 18

    // Dynamic typography synchronized from ConfigService
    property string fontFamily: "Noto Sans"
    property int fontBaseSize: 15
    property real fontScale: 1.0

    readonly property int fontXs: Math.max(11, Math.round((fontBaseSize - 3) * fontScale))
    readonly property int fontSm: Math.max(12, Math.round((fontBaseSize - 1) * fontScale))
    readonly property int fontMd: Math.max(13, Math.round(fontBaseSize * fontScale))
    readonly property int fontLg: Math.max(15, Math.round((fontBaseSize + 3) * fontScale))
    readonly property int fontXl: Math.max(18, Math.round((fontBaseSize + 9) * fontScale))
    readonly property int fontDisplay: Math.max(36, Math.round((fontBaseSize + 33) * fontScale))

    readonly property int fontCaption: fontXs
    readonly property int fontSubhead: fontSm
    readonly property int fontBody: fontMd
    readonly property int fontHeadline: fontLg
    readonly property int fontTitle: fontXl

    // Lightweight GPU-friendly motion system (opacity + translate only)
    property bool animationsEnabled: true
    property bool reduceMotion: false
    property string animationIntensity: "balanced" // "subtle" | "balanced" | "expressive"
    property real animationSpeed: 1.0              // 0.5x .. 2.0x

    readonly property bool motionActive: animationsEnabled && !reduceMotion
    readonly property real intensityMultiplier: {
        if (animationIntensity === "subtle") return 0.75
        if (animationIntensity === "expressive") return 1.25
        return 1.0
    }

    function duration(baseMs) {
        if (!motionActive || baseMs <= 0) return 0
        const safeSpeed = Math.max(0.5, Math.min(2.0, animationSpeed))
        return Math.max(60, Math.min(320, Math.round((baseMs * intensityMultiplier) / safeSpeed)))
    }

    readonly property int animInstant: duration(80)
    readonly property int animFast: duration(125)
    readonly property int animNormal: duration(175)
    readonly property int animDock: duration(200)
    readonly property int animSlow: duration(230)

    readonly property int easeOut: Easing.OutCubic
    readonly property int easeIn: Easing.InCubic
    readonly property int easeSpring: Easing.OutCubic
    readonly property real springOvershoot: 0.0

    readonly property real pressScale: motionActive ? 0.97 : 1.0
    readonly property real iconLaunchScale: motionActive ? 1.05 : 1.0
    readonly property real popupStartScale: motionActive ? 0.98 : 1.0
}
