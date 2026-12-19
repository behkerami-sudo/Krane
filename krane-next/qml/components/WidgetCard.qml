import QtQuick
import KraneNext

// Shared base surface for every Krane Next desktop widget.
// Centralizes background color, radius, subtle top highlight, GPU-cheap shadow lip,
// edit-mode drag handling, and optional corner resize so every widget feels unified.
Item {
    id: root
    property string widgetId: ""
    property bool editMode: false
    property bool resizable: false
    property int minW: Theme.widgetMinWidth
    property int maxW: Theme.widgetMaxWidth
    property int minH: Theme.widgetMinHeight
    property int maxH: Theme.widgetMaxHeight
    property int contentPadding: Theme.widgetPadding
    property bool pressedFeedback: false

    default property alias contentData: body.data

    signal movedTo(real px, real py)
    signal resizedTo(int w, int h)

    width: Theme.widgetWidth
    height: Theme.widgetHeight
    scale: (!editMode && pressedFeedback) ? 0.985 : 1.0

    Behavior on scale {
        NumberAnimation { duration: Theme.animInstant; easing.type: Theme.easeOut }
    }

    // Subtle GPU-cheap offset shadow (no blur shaders on MT8183 Mali-G72)
    Rectangle {
        anchors.fill: surface
        anchors.topMargin: 3
        anchors.bottomMargin: -3
        radius: surface.radius
        color: Theme.shadowSoft
    }

    // Unified widget card surface
    Rectangle {
        id: surface
        anchors.fill: parent
        radius: Theme.widgetRadius
        color: (typeof windowManager !== "undefined" && !windowManager.compositorActive)
            ? Theme.bgWidgetOpaque
            : Theme.bgWidget
        border.width: root.editMode ? 2 : 1
        border.color: root.editMode ? Theme.primary : Theme.borderSubtle
        clip: true

        // Crisp iPadOS-style 1px top inner highlight
        Rectangle {
            visible: !root.editMode
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: surface.radius * 0.65
            anchors.rightMargin: surface.radius * 0.65
            anchors.topMargin: 1
            height: 1
            color: Theme.borderTopHighlight
            opacity: 0.75
        }

        Item {
            id: body
            anchors.fill: parent
            anchors.margins: root.contentPadding
        }
    }

    // Shared Edit Mode drag overlay
    MouseArea {
        anchors.fill: parent
        enabled: root.editMode
        cursorShape: root.editMode ? Qt.SizeAllCursor : Qt.ArrowCursor
        drag.target: root
        z: 8
        onReleased: root.movedTo(root.x, root.y)
    }

    // Optional Edit Mode bottom-right touch-friendly resize handle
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
            anchors.margins: 6
            color: Theme.primary
            opacity: resizeArea.pressed ? 1.0 : 0.85
        }

        MouseArea {
            id: resizeArea
            anchors.fill: parent
            cursorShape: Qt.SizeFDiagCursor
            property real startX: 0
            property real startY: 0
            property real startW: 0
            property real startH: 0

            onPressed: (mouse) => {
                const pt = mapToItem(root.parent, mouse.x, mouse.y)
                startX = pt.x
                startY = pt.y
                startW = root.width
                startH = root.height
            }
            onPositionChanged: (mouse) => {
                if (!pressed) return
                const pt = mapToItem(root.parent, mouse.x, mouse.y)
                const nw = Math.max(root.minW, Math.min(root.maxW, Math.round(startW + (pt.x - startX))))
                const nh = Math.max(root.minH, Math.min(root.maxH, Math.round(startH + (pt.y - startY))))
                root.width = nw
                root.height = nh
            }
            onReleased: {
                root.resizedTo(Math.round(root.width), Math.round(root.height))
            }
        }
    }
}
