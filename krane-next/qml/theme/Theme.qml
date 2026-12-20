pragma Singleton
import QtQuick

QtObject {
    // =========================================================================
    // Unified Krane Next Tablet OS Design System
    // Refined flat geometric surfaces, floating rounded dock, restrained red accent.
    // Strictly lightweight for ARM64 / MT8183 / Mali-G72 (zero blur shaders).
    // =========================================================================
    property string colorMode: "light" // "light" | "dark"
    readonly property bool isLight: colorMode === "light"

    // Desktop canvas (calm flat neutral tone that lets white/charcoal cards float cleanly)
    readonly property color bgDesktopTop: isLight ? "#ECEEF2" : "#0D0E11"
    readonly property color bgDesktopMid: isLight ? "#E8EBF0" : "#0C0D10"
    readonly property color bgDesktopBottom: isLight ? "#E3E6EC" : "#0B0C0F"

    // Primary shell surfaces (Floating Dock, Launcher, Popovers, Settings, Files)
    readonly property color bgPanel: isLight ? "#F5FFFFFF" : "#F515161A"
    readonly property color bgPanelOpaque: isLight ? "#FFFFFF" : "#15161A"
    readonly property color bgSurface: isLight ? "#FFFFFF" : "#18191E"
    readonly property color bgSurfaceSolid: isLight ? "#FFFFFF" : "#18191E"
    readonly property color bgSurfaceElevated: isLight ? "#FFFFFF" : "#212229"
    readonly property color bgSurfaceHover: isLight ? "#F0F2F6" : "#282A32"
    readonly property color bgSurfacePressed: isLight ? "#E3E6EE" : "#32343E"
    readonly property color bgSidebar: isLight ? "#F5F6F9" : "#121317"
    readonly property color bgWindowCanvas: isLight ? "#F4F5F8" : "#111216"

    // Unified active / inactive window chrome tokens (mirrored in Openbox KraneNext themes)
    readonly property color windowActiveBar: isLight ? "#FFFFFF" : "#1B1C22"
    readonly property color windowInactiveBar: isLight ? "#F2F3F7" : "#141519"
    readonly property color windowBorderActive: isLight ? "#CFD4DF" : "#363844"
    readonly property color windowBorderInactive: isLight ? "#E1E4EC" : "#262830"

    // Harmonized card, control, and track hierarchy (strictly flat tonal contrast)
    readonly property color bgCard: isLight ? "#FFFFFF" : "#1D1E24"
    readonly property color bgCardMuted: isLight ? "#F4F5F8" : "#22232A"
    readonly property color bgCardStrong: isLight ? "#EAECEF" : "#2A2C35"
    readonly property color bgControl: isLight ? "#EFF1F5" : "#262830"
    readonly property color bgTrack: isLight ? "#D9DCE5" : "#343742"
    readonly property color bgTileInactive: isLight ? "#F1F3F7" : "#22242B"
    readonly property color bgTileDisabled: isLight ? "#E8EAF0" : "#1B1C22"
    readonly property color bgBadgeNeutral: isLight ? "#E5E7EF" : "#2D2F39"

    // Dock window chip states
    readonly property color dockChipIdle: isLight ? "#F1F3F7" : "#22242B"
    readonly property color dockChipActive: isLight ? "#E4E7F0" : "#30333F"
    readonly property color dockChipOccupied: isLight ? "#E8EBF2" : "#292B34"
    readonly property color dockChipEmpty: isLight ? "#F2F4F8" : "#1E1F26"

    // Unified flat Desktop Widget surface across ALL widgets (zero drop shadow)
    readonly property color bgWidget: isLight ? "#FFFFFF" : "#18191E"
    readonly property color bgWidgetOpaque: isLight ? "#FFFFFF" : "#18191E"

    // Flat secondary sheets (Programs drawer / sheets)
    readonly property color glassSheet: isLight ? "#F6F7FA" : "#121317"
    readonly property color glassSheenTop: "transparent"
    readonly property color glassPill: isLight ? "#EFF1F5" : "#22242B"
    readonly property color glassTile: isLight ? "#FFFFFF" : "#1B1C22"
    readonly property color glassTileHover: isLight ? "#F0F2F6" : "#262831"
    readonly property color glassRimInner: isLight ? "#E2E5ED" : "#282A33"
    readonly property color glassRimBottom: "transparent"
    readonly property color glassCaptionBand: isLight ? "#FFFFFF" : "#18191E"

    // Hairline borders only; shadows disabled per flat ARM-friendly design system
    readonly property color borderSubtle: isLight ? "#E3E6EE" : "#282A33"
    readonly property color borderStrong: isLight ? "#CDD2DD" : "#393C48"
    readonly property color borderTopHighlight: "transparent"
    readonly property color shadowSoft: "transparent"
    readonly property color shadowStrong: "transparent"

    // Dynamic accent (restrained crimson default) & semantic colors
    property color primary: "#D32F2F"
    readonly property color primarySoft: Qt.rgba(primary.r, primary.g, primary.b, isLight ? 0.11 : 0.19)
    readonly property color primaryBorder: Qt.rgba(primary.r, primary.g, primary.b, isLight ? 0.36 : 0.48)
    readonly property color primaryHover: Qt.lighter(primary, isLight ? 1.08 : 1.12)
    readonly property color accent: isLight ? "#18191E" : "#FAFAFC"
    readonly property color accentTintSoft: isLight ? "#1218191E" : "#1AFFFFFF"
    readonly property color weatherAccent: primary
    readonly property color weatherTintSoft: primarySoft

    // High-contrast ink tokens
    readonly property color textPrimary: isLight ? "#111216" : "#FAFAFC"
    readonly property color textSecondary: isLight ? "#525663" : "#A2A6B3"
    readonly property color textMuted: isLight ? "#6E7382" : "#7A7E8C"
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

    // Monochrome contrast surface tokens for hero tiles
    readonly property color tileContrastBg: isLight ? "#14151A" : "#FAFAFC"
    readonly property color tileContrastText: isLight ? "#FFFFFF" : "#14151A"
    readonly property color tileContrastSub: isLight ? "#B5B9C5" : "#525663"

    // =========================================================================
    // Unified Tablet Sizing System — 10.1" FHD (1920x1200)
    // =========================================================================
    property bool touchMode: true

    // Clean geometric corner radii (reused across shell, Settings, Files, and QSS)
    readonly property int radiusSm: 8
    readonly property int radiusMd: 12
    readonly property int radiusLg: 16
    readonly property int radiusXl: 20
    readonly property int radiusWindow: 20
    readonly property int radiusPill: 999

    // Consistent spacing rhythm
    readonly property int spaceXs: 6
    readonly property int spaceSm: 10
    readonly property int spaceMd: 14
    readonly property int spaceLg: 18
    readonly property int spaceXl: 24
    readonly property int space2xl: 32
    readonly property int cardPadding: 16
    readonly property int controlGap: 10

    // Standard shell window chrome dimensions
    readonly property int windowBarHeight: touchMode ? 46 : 40
    readonly property int settingsSidebarWidth: 256

    // Unified Modular Desktop Widget Tile Grid (Small 1x1, Medium 2x1, Tall 1x2, Large 2x2)
    readonly property int widgetGap: 16
    readonly property int widgetMargin: 24
    readonly property int widgetPadding: 16
    readonly property int widgetRadius: 20

    readonly property int tileSmallW: 156
    readonly property int tileSmallH: 156
    readonly property int tileMediumW: tileSmallW * 2 + widgetGap   // 328
    readonly property int tileMediumH: tileSmallH                   // 156
    readonly property int tileTallW: tileSmallW                     // 156
    readonly property int tileTallH: tileSmallH * 2 + widgetGap     // 328
    readonly property int tileLargeW: tileSmallW * 2 + widgetGap    // 328
    readonly property int tileLargeH: tileSmallH * 2 + widgetGap    // 328

    function widgetWidthForSize(sizeKey) {
        if (sizeKey === "small" || sizeKey === "tall") return tileSmallW
        if (sizeKey === "large" || sizeKey === "wide") return tileLargeW
        return tileMediumW
    }
    function widgetHeightForSize(sizeKey) {
        if (sizeKey === "tall" || sizeKey === "large") return tileLargeH
        return tileMediumH
    }

    // Legacy aliases preserved for compatibility
    readonly property int widgetWidth: tileMediumW
    readonly property int widgetHeight: tileMediumH
    readonly property int widgetMinWidth: 148
    readonly property int widgetMaxWidth: 640
    readonly property int widgetMinHeight: 140
    readonly property int widgetMaxHeight: 480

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

    // Lightweight GPU-friendly motion system (opacity + translate/scale only)
    property bool animationsEnabled: true
    property bool reduceMotion: false
    property string ambientAnimations: "smart"     // "smart" | "continuous" | "off"
    property bool desktopActive: true              // false when covered by maximized window / launcher / files
    property bool windowDragging: false            // true during window or widget drag/resize to keep 60Hz smooth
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
    readonly property int animPage: duration(185)
    readonly property int animDock: duration(200)
    readonly property int animSheet: duration(215)
    readonly property int animSlow: duration(240)

    readonly property int easeOut: Easing.OutCubic
    readonly property int easeIn: Easing.InCubic
    readonly property int easeSpring: Easing.OutCubic
    readonly property int easeEmphasized: Easing.OutQuint
    readonly property real springOvershoot: 0.0

    readonly property real pressScale: motionActive ? 0.97 : 1.0
    readonly property real iconLaunchScale: motionActive ? 1.05 : 1.0
    readonly property real popupStartScale: motionActive ? 0.98 : 1.0
}
