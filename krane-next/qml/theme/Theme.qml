pragma Singleton
import QtQuick

QtObject {
    // Remix OS for PC inspired dark slate palette (ARM-friendly without heavy blur)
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
    readonly property color primarySoft: "#332196F3"
    readonly property color accent: "#00BCD4"
    readonly property color textPrimary: "#F1F5F9"
    readonly property color textSecondary: "#94A3B8"
    readonly property color textMuted: "#64748B"

    readonly property color danger: "#EF5350"
    readonly property color warning: "#FFB74D"
    readonly property color success: "#4CAF50"

    // Dimensions & spacing
    readonly property int radiusSm: 6
    readonly property int radiusMd: 10
    readonly property int radiusLg: 12
    readonly property int radiusXl: 14

    readonly property string fontFamily: "Noto Sans"
    readonly property int fontXs: 11
    readonly property int fontSm: 12
    readonly property int fontMd: 13
    readonly property int fontLg: 15
    readonly property int fontXl: 20

    // Snappy motion curves tuned for 60 FPS on ARM GPUs
    readonly property int animFast: 120
    readonly property int animNormal: 180
}
