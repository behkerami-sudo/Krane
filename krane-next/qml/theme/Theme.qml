pragma Singleton
import QtQuick

QtObject {
    // Remix OS for PC + KDE Next inspired dark slate palette (ARM-friendly without heavy blur)
    readonly property color bgPanel: "#E6141921"
    readonly property color bgPanelOpaque: "#141921"
    readonly property color bgSurface: "#EE1E2530"
    readonly property color bgSurfaceSolid: "#1E2530"
    readonly property color bgSurfaceHover: "#283140"
    readonly property color bgSurfacePressed: "#313C4E"
    readonly property color bgWidget: "#BF171D27"
    readonly property color borderSubtle: "#1FFFFFFF"
    readonly property color borderStrong: "#33FFFFFF"

    property color primary: "#2196F3"
    readonly property color primarySoft: Qt.rgba(primary.r, primary.g, primary.b, 0.20)
    readonly property color primaryBorder: Qt.rgba(primary.r, primary.g, primary.b, 0.35)
    readonly property color primaryHover: Qt.lighter(primary, 1.15)
    readonly property color accent: "#00BCD4"
    readonly property color textPrimary: "#F1F5F9"
    readonly property color textSecondary: "#94A3B8"
    readonly property color textMuted: "#64748B"

    readonly property color danger: "#EF5350"
    readonly property color warning: "#FFB74D"
    readonly property color success: "#4CAF50"

    // Dimensions & spacing (touchMode expands hit areas for 1200x1920 Duet panel)
    property bool touchMode: true
    property bool animationsEnabled: true

    readonly property int radiusSm: 6
    readonly property int radiusMd: 10
    readonly property int radiusLg: 12
    readonly property int radiusXl: 14

    readonly property int touchTarget: touchMode ? 40 : 32
    readonly property string fontFamily: "Noto Sans"
    readonly property int fontXs: 11
    readonly property int fontSm: 12
    readonly property int fontMd: 13
    readonly property int fontLg: 15
    readonly property int fontXl: 20

    // Restrained motion durations tuned for MT8183 Mali-G72 (0 when reduced motion enabled)
    readonly property int animFast: animationsEnabled ? 110 : 0
    readonly property int animNormal: animationsEnabled ? 170 : 0
}
