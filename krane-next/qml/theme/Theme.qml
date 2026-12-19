pragma Singleton
import QtQuick

QtObject {
    // =========================================================================
    // Unified Semantic Color System — Dark & Light (MT8183-friendly, zero blur)
    // =========================================================================
    property string colorMode: "dark" // "dark" | "light"
    readonly property bool isLight: colorMode === "light"

    // Desktop background gradient (calm, restrained slate or daylight mist)
    readonly property color bgDesktopTop: isLight ? "#E8EEF7" : "#0F1724"
    readonly property color bgDesktopMid: isLight ? "#DCE5F2" : "#132136"
    readonly property color bgDesktopBottom: isLight ? "#CFD9EA" : "#0C131E"

    // Primary shell surfaces (Dock, Sidebar, Popovers, Settings)
    readonly property color bgPanel: isLight ? "#EBEDF1F7" : "#EB141A24"
    readonly property color bgPanelOpaque: isLight ? "#EDF1F7" : "#141A24"
    readonly property color bgSurface: isLight ? "#F5F7F9FC" : "#F21B2230"
    readonly property color bgSurfaceSolid: isLight ? "#F7F9FC" : "#1B2230"
    readonly property color bgSurfaceElevated: isLight ? "#FFFFFF" : "#222B3B"
    readonly property color bgSurfaceHover: isLight ? "#E4EAF3" : "#2A3447"
    readonly property color bgSurfacePressed: isLight ? "#D7E0EE" : "#334055"
    readonly property color bgSidebar: isLight ? "#E8EEF6" : "#0F151F"

    // Harmonized card, control, and track hierarchy (eliminates ad-hoc alpha noise)
    readonly property color bgCard: isLight ? "#CCFFFFFF" : "#12FFFFFF"
    readonly property color bgCardStrong: isLight ? "#F0FFFFFF" : "#1CFFFFFF"
    readonly property color bgControl: isLight ? "#120F172A" : "#1EFFFFFF"
    readonly property color bgTrack: isLight ? "#200F172A" : "#2EFFFFFF"
    readonly property color bgTileInactive: isLight ? "#D9FFFFFF" : "#99242C3A"
    readonly property color bgTileDisabled: isLight ? "#66CBD5E1" : "#401E2530"
    readonly property color bgBadgeNeutral: isLight ? "#220F172A" : "#44000000"

    // Dock window chip states
    readonly property color dockChipIdle: isLight ? "#100F172A" : "#12FFFFFF"
    readonly property color dockChipActive: isLight ? "#220F172A" : "#26FFFFFF"
    readonly property color dockChipOccupied: isLight ? "#1A0F172A" : "#22FFFFFF"
    readonly property color dockChipEmpty: isLight ? "#0C0F172A" : "#10FFFFFF"

    // Unified Desktop Widget surface across ALL widgets
    readonly property color bgWidget: isLight ? "#E8FFFFFF" : "#D91A2230"
    readonly property color bgWidgetOpaque: isLight ? "#FFFFFF" : "#1A2230"

    // Layered 2D spatial glass surfaces (lightweight alpha/specular simulation, zero blur shaders)
    readonly property color glassSheet: isLight ? "#E2F2F6FC" : "#DC141B28"
    readonly property color glassSheenTop: isLight ? "#55FFFFFF" : "#18FFFFFF"
    readonly property color glassPill: isLight ? "#B8FFFFFF" : "#1FFFFFFF"
    readonly property color glassTile: isLight ? "#D6FFFFFF" : "#22FFFFFF"
    readonly property color glassTileHover: isLight ? "#F5FFFFFF" : "#30FFFFFF"
    readonly property color glassRimInner: isLight ? "#F2FFFFFF" : "#32FFFFFF"
    readonly property color glassRimBottom: isLight ? "#140F172A" : "#38000000"
    readonly property color glassCaptionBand: isLight ? "#EAFFFFFF" : "#C8141A24"

    // Borders, specular top highlight, and lightweight GPU-cheap depth shadows
    readonly property color borderSubtle: isLight ? "#180F172A" : "#1FFFFFFF"
    readonly property color borderStrong: isLight ? "#2C0F172A" : "#30FFFFFF"
    readonly property color borderTopHighlight: isLight ? "#D9FFFFFF" : "#26FFFFFF"
    readonly property color shadowSoft: isLight ? "#1A0F172A" : "#3A000000"
    readonly property color shadowStrong: isLight ? "#2E0F172A" : "#58000000"

    // Dynamic accent & semantic colors
    property color primary: "#2196F3"
    readonly property color primarySoft: Qt.rgba(primary.r, primary.g, primary.b, isLight ? 0.14 : 0.20)
    readonly property color primaryBorder: Qt.rgba(primary.r, primary.g, primary.b, isLight ? 0.38 : 0.42)
    readonly property color primaryHover: Qt.lighter(primary, 1.12)
    readonly property color accent: isLight ? "#0891B2" : "#00BCD4"
    readonly property color accentTintSoft: Qt.rgba(accent.r, accent.g, accent.b, isLight ? 0.14 : 0.22)
    readonly property color weatherAccent: isLight ? "#6D4EC6" : "#B79CED"
    readonly property color weatherTintSoft: Qt.rgba(weatherAccent.r, weatherAccent.g, weatherAccent.b, isLight ? 0.14 : 0.24)

    // Typography contrast tokens
    readonly property color textPrimary: isLight ? "#111827" : "#F4F6FA"
    readonly property color textSecondary: isLight ? "#475569" : "#AAB4C4"
    readonly property color textMuted: isLight ? "#64748B" : "#768399"
    readonly property color textOnPrimary: "#FFFFFF"
    readonly property color textOnPrimarySubtle: "#E0FFFFFF"

    // Status tokens + tinted soft backgrounds
    readonly property color danger: isLight ? "#DC2626" : "#EF5350"
    readonly property color dangerSoft: Qt.rgba(danger.r, danger.g, danger.b, isLight ? 0.12 : 0.18)
    readonly property color dangerHover: Qt.rgba(danger.r, danger.g, danger.b, isLight ? 0.18 : 0.24)
    readonly property color dangerPressed: Qt.rgba(danger.r, danger.g, danger.b, isLight ? 0.26 : 0.32)

    readonly property color warning: isLight ? "#D97706" : "#FFB74D"
    readonly property color warningSoft: Qt.rgba(warning.r, warning.g, warning.b, isLight ? 0.14 : 0.22)

    readonly property color success: isLight ? "#16A34A" : "#4CAF50"
    readonly property color successSoft: Qt.rgba(success.r, success.g, success.b, isLight ? 0.14 : 0.20)

    // =========================================================================
    // Unified Tablet Sizing System — referenced to iPadOS on 10.1" FHD (1920x1200)
    // =========================================================================
    property bool touchMode: true

    // Softer iPadOS-like corner radii
    readonly property int radiusSm: 8
    readonly property int radiusMd: 12
    readonly property int radiusLg: 16
    readonly property int radiusXl: 20

    // Spacing rhythm
    readonly property int spaceXs: 6
    readonly property int spaceSm: 10
    readonly property int spaceMd: 14
    readonly property int spaceLg: 18
    readonly property int spaceXl: 24

    // Harmonized Desktop Widget Grid Metrics
    readonly property int widgetWidth: 284
    readonly property int widgetHeight: 152
    readonly property int widgetMinWidth: 220
    readonly property int widgetMaxWidth: 440
    readonly property int widgetMinHeight: 120
    readonly property int widgetMaxHeight: 260
    readonly property int widgetRadius: radiusXl
    readonly property int widgetPadding: 16
    readonly property int widgetGap: 16
    readonly property int widgetMargin: 24

    // Finger-friendly hit targets (44-48 logical px in touch mode)
    readonly property int touchTarget: touchMode ? 46 : 36
    readonly property int controlHeight: touchMode ? 44 : 36
    readonly property int rowHeight: touchMode ? 48 : 38
    readonly property int toolbarHeight: touchMode ? 60 : 52

    // Balanced icon proportions paired with typography scale
    readonly property int iconSm: touchMode ? 18 : 16
    readonly property int iconMd: touchMode ? 22 : 18
    readonly property int iconLg: touchMode ? 26 : 22
    readonly property int iconDock: touchMode ? 30 : 24
    readonly property int iconTile: touchMode ? 22 : 18

    // Dynamic typography synchronized from ConfigService (default 15px body ≈ iPadOS 16-17pt feel)
    property string fontFamily: "Noto Sans"
    property int fontBaseSize: 15
    property real fontScale: 1.0

    // Clear tablet-distance type ramp (Caption / Subhead / Body / Headline / Title)
    readonly property int fontXs: Math.max(11, Math.round((fontBaseSize - 3) * fontScale))     // 12px default
    readonly property int fontSm: Math.max(12, Math.round((fontBaseSize - 1) * fontScale))     // 14px default
    readonly property int fontMd: Math.max(13, Math.round(fontBaseSize * fontScale))           // 15px default
    readonly property int fontLg: Math.max(15, Math.round((fontBaseSize + 3) * fontScale))     // 18px default
    readonly property int fontXl: Math.max(18, Math.round((fontBaseSize + 9) * fontScale))     // 24px default
    readonly property int fontDisplay: Math.max(36, Math.round((fontBaseSize + 35) * fontScale)) // 50px clock/temp

    readonly property int fontCaption: fontXs
    readonly property int fontSubhead: fontSm
    readonly property int fontBody: fontMd
    readonly property int fontHeadline: fontLg
    readonly property int fontTitle: fontXl

    // iPadOS-inspired GPU-friendly motion system (opacity + transform only)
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

    // Restrained, consistent timing tokens (120-250 ms target range on MT8183 Mali-G72)
    readonly property int animInstant: duration(85)
    readonly property int animFast: duration(135)
    readonly property int animNormal: duration(190)
    readonly property int animDock: duration(220)
    readonly property int animSlow: duration(245)

    // Smooth curves & restrained spring-like overshoot (no childish bouncing)
    readonly property int easeOut: Easing.OutCubic
    readonly property int easeIn: Easing.InCubic
    readonly property int easeSpring: Easing.OutBack
    readonly property real springOvershoot: {
        if (!motionActive) return 0.0
        if (animationIntensity === "subtle") return 0.40
        if (animationIntensity === "expressive") return 1.20
        return 0.80
    }

    // Subtle transform feedback values
    readonly property real pressScale: {
        if (!motionActive) return 1.0
        if (animationIntensity === "subtle") return 0.96
        if (animationIntensity === "expressive") return 0.90
        return 0.93
    }
    readonly property real iconLaunchScale: {
        if (!motionActive) return 1.0
        if (animationIntensity === "subtle") return 1.06
        if (animationIntensity === "expressive") return 1.15
        return 1.10
    }
    readonly property real popupStartScale: {
        if (!motionActive) return 1.0
        if (animationIntensity === "subtle") return 0.98
        if (animationIntensity === "expressive") return 0.92
        return 0.95
    }
}
