import QtQuick
import QtQuick.Controls.Basic
import KraneNext

ComboBox {
    id: root
    implicitHeight: Theme.controlHeight
    implicitWidth: 232
    font.family: Theme.fontFamily
    font.pixelSize: Theme.fontSm

    contentItem: Text {
        leftPadding: 12
        rightPadding: root.indicator.width + 12
        text: root.displayText
        font: root.font
        color: Theme.textPrimary
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
    }

    indicator: Text {
        x: root.width - width - 12
        y: (root.height - height) / 2
        text: "▾"
        color: Theme.textSecondary
        font.pixelSize: 13
    }

    background: Rectangle {
        radius: Theme.radiusSm
        color: root.pressed ? Theme.bgSurfacePressed : (root.hovered ? Theme.bgSurfaceHover : Theme.bgControl)
        border.width: 1
        border.color: root.popup.visible ? Theme.primary : Theme.borderSubtle

        Behavior on color { ColorAnimation { duration: Theme.animInstant } }
    }

    delegate: ItemDelegate {
        id: itemDel
        required property var modelData
        required property int index
        width: root.width
        height: Theme.rowHeight

        contentItem: Text {
            text: root.textRole ? (typeof itemDel.modelData === "object" ? itemDel.modelData[root.textRole] : itemDel.modelData) : itemDel.modelData
            color: root.currentIndex === itemDel.index ? Theme.primary : Theme.textPrimary
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSm
            font.weight: root.currentIndex === itemDel.index ? Font.DemiBold : Font.Normal
            verticalAlignment: Text.AlignVCenter
            elide: Text.ElideRight
            leftPadding: 10
            rightPadding: 10
        }

        background: Rectangle {
            radius: Theme.radiusSm
            color: root.currentIndex === itemDel.index
                ? Theme.primarySoft
                : (itemDel.highlighted ? Theme.bgSurfaceHover : "transparent")
        }
    }

    popup: Popup {
        y: root.height + 4
        width: root.width
        implicitHeight: Math.min(260, contentItem.implicitHeight + 8)
        padding: 4

        contentItem: ListView {
            clip: true
            implicitHeight: contentHeight
            model: root.popup.visible ? root.delegateModel : null
            currentIndex: root.highlightedIndex
            ScrollIndicator.vertical: ScrollIndicator {}
        }

        background: Rectangle {
            color: Theme.bgSurfaceSolid
            border.width: 1
            border.color: Theme.borderStrong
            radius: Theme.radiusMd
        }
    }
}
