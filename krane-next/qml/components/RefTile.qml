import QtQuick
import KraneNext

// Unified flat Nothing-style reference widget surface.
// Preserves full drag/resize Edit Mode contract with WidgetCard.qml.
// Zero drop shadow, zero blur shader, minimal memory footprint on ARM64 MT8183.
Item {
    id: root
    property string widgetId: ""
    property string sizePreset: "small" // "small" (156x156) | "medium"/"wide" (328x156) | "tall" (156x328) | "large" (328x328)
    property string shape: "rect"       // "rect" | "circle" | "pill" | "cluster"
    property string tone: "light"       // "light" | "dark" | "red"
    property bool clipContent: false
    property bool editMode: false
    property bool resizable: false
    property int minW: Theme.widgetMinWidth
    property int maxW: Theme.widgetMaxWidth
    property int minH: Theme.widgetMinHeight
    property int maxH: Theme.widgetMaxHeight
    property int contentPadding: 14
    property bool pressedFeedback: false
    property real customRadius: -1

    default property alias contentData: body.data

    signal movedTo(real px, real py)
    signal resizedTo(int w, int h)

    readonly property color surfaceColor: {
        if (tone === "dark") return "#1B1B1D"
        if (tone === "red") return "#D71921"
        return "#FFFFFF"
    }
    readonly property color fgPrimary: tone === "light" ? "#151618" : "#FFFFFF"
    readonly property color fgSecondary: tone === "light" ? "#6F737B" : (tone === "red" ? "#FFD6D8" : "#969AA3")
    readonly property color fgMuted: tone === "light" ? "#A3A7AF" : (tone === "red" ? "#F7A6AA" : "#5B5E66")
    readonly property color dotOff: tone === "light" ? "#E1E4EA" : (tone === "red" ? "#A8131A" : "#34363B")

    width: sizePreset === "wide" ? Theme.tileMediumW : Theme.widgetWidthForSize(sizePreset)
    height: sizePreset === "wide" ? Theme.tileMediumH : Theme.widgetHeightForSize(sizePreset)
    scale: (!editMode && pressedFeedback) ? Theme.pressScale : 1.0

    Behavior on scale {
        NumberAnimation { duration: Theme.animInstant; easing.type: Theme.easeOut }
    }

    Rectangle {
        id: surface
        anchors.fill: parent
        visible: root.shape !== "cluster"
        radius: {
            if (root.shape === "circle" || root.shape === "pill") return Math.min(width, height) / 2
            if (root.customRadius >= 0) return root.customRadius
            return Math.min(26, Math.round(Math.min(width, height) * 0.17))
        }
        color: root.surfaceColor
        clip: root.clipContent
        border.width: root.editMode ? 2 : (root.tone === "light" ? 1 : 0)
        border.color: root.editMode ? Theme.primary : "#E2E5EB"
    }

    // Subtle edit-mode frame for transparent clusters of mini pills/circles
    Rectangle {
        anchors.fill: parent
        visible: root.shape === "cluster" && root.editMode
        radius: 22
        color: "transparent"
        border.width: 2
        border.color: Theme.primary
    }

    Item {
        id: body
        anchors.fill: parent
        anchors.margins: root.shape === "cluster" ? 0 : root.contentPadding
    }

    // Shared Edit Mode drag overlay
    MouseArea {
        anchors.fill: parent
        enabled: root.editMode
        cursorShape: root.editMode ? Qt.SizeAllCursor : Qt.ArrowCursor
        drag.target: root
        z: 8
        property bool draggingSelf: false

        function endDrag() {
            if (draggingSelf) {
                draggingSelf = false
                Theme.windowDragging = false
            }
        }

        onPressed: {
            if (root.editMode) {
                draggingSelf = true
                Theme.windowDragging = true
            }
        }
        onReleased: {
            endDrag()
            root.movedTo(root.x, root.y)
        }
        onCanceled: endDrag()
        onEnabledChanged: if (!enabled) endDrag()
        Component.onDestruction: endDrag()
    }

    // Optional Edit Mode resize handle
    Item {
        visible: root.editMode && root.resizable
        width: 28
        height: 28
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        z: 10

        Rectangle {
            width: 11
            height: 11
            radius: 3
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.margins: 5
            color: Theme.primary
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.SizeFDiagCursor
            property real startX: 0
            property real startY: 0
            property real startW: 0
            property real startH: 0
            property bool resizingSelf: false

            function endResize() {
                if (resizingSelf) {
                    resizingSelf = false
                    Theme.windowDragging = false
                }
            }

            onPressed: (mouse) => {
                const pt = mapToItem(root.parent, mouse.x, mouse.y)
                startX = pt.x
                startY = pt.y
                startW = root.width
                startH = root.height
                resizingSelf = true
                Theme.windowDragging = true
            }
            onPositionChanged: (mouse) => {
                if (!pressed) return
                const pt = mapToItem(root.parent, mouse.x, mouse.y)
                root.width = Math.max(root.minW, Math.min(root.maxW, Math.round(startW + (pt.x - startX))))
                root.height = Math.max(root.minH, Math.min(root.maxH, Math.round(startH + (pt.y - startY))))
            }
            onReleased: {
                endResize()
                root.resizedTo(Math.round(root.width), Math.round(root.height))
            }
            onCanceled: endResize()
            onVisibleChanged: if (!visible) endResize()
            Component.onDestruction: endResize()
        }
    }
}
