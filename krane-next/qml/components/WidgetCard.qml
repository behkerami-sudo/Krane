import QtQuick
import KraneNext

// Strictly flat shared base surface for every Krane Next desktop widget.
// Zero drop shadows, zero gradients, consistent rounded corners and grid sizing.
Item {
    id: root
    property string widgetId: ""
    property string sizePreset: "medium" // "small" | "medium" | "large"
    property bool editMode: false
    property bool resizable: false
    property int minW: Theme.widgetMinWidth
    property int maxW: Theme.widgetMaxWidth
    property int minH: Theme.widgetMinHeight
    property int maxH: Theme.widgetMaxHeight
    property int contentPadding: Theme.widgetPadding
    property bool pressedFeedback: false
    property bool contrastSurface: false

    default property alias contentData: body.data

    signal movedTo(real px, real py)
    signal resizedTo(int w, int h)

    width: Theme.widgetWidthForSize(sizePreset)
    height: Theme.widgetHeightForSize(sizePreset)
    scale: (!editMode && pressedFeedback) ? Theme.pressScale : 1.0

    Behavior on scale {
        NumberAnimation { duration: Theme.animInstant; easing.type: Theme.easeOut }
    }

    // Flat geometric widget surface (no drop shadow, no bevel highlight, no unnecessary clip node)
    Rectangle {
        id: surface
        anchors.fill: parent
        radius: Theme.widgetRadius
        color: root.contrastSurface ? Theme.tileContrastBg : Theme.bgWidget
        border.width: root.editMode ? 2 : 1
        border.color: root.editMode ? Theme.primary : (root.contrastSurface ? "transparent" : Theme.borderSubtle)

        Item {
            id: body
            anchors.fill: parent
            anchors.margins: root.contentPadding
        }
    }

    // Shared Edit Mode drag overlay
    MouseArea {
        id: dragArea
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

    // Optional Edit Mode bottom-right touch-friendly resize handle
    Item {
        visible: root.editMode && root.resizable
        width: 30
        height: 30
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        z: 10

        Rectangle {
            width: 12
            height: 12
            radius: 3
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.margins: 6
            color: Theme.primary
        }

        MouseArea {
            id: resizeArea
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
                const nw = Math.max(root.minW, Math.min(root.maxW, Math.round(startW + (pt.x - startX))))
                const nh = Math.max(root.minH, Math.min(root.maxH, Math.round(startH + (pt.y - startY))))
                root.width = nw
                root.height = nh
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
