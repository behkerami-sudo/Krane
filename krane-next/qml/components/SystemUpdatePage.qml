import QtQuick
import QtQuick.Controls.Basic
import KraneNext

// Flat Material geometric System Update page integrated into Krane Settings.
// Communicates strictly through updateManager (zero root privileges exposed to QML).
Column {
    id: root
    width: parent ? parent.width : 640
    spacing: 14

    property bool confirmInstallOpen: false
    property bool confirmRollbackOpen: false
    property bool showBuildLog: false

    readonly property var steps: [
        { id: "check", label: "Check" },
        { id: "download", label: "Download" },
        { id: "validate", label: "Validate" },
        { id: "build", label: "Build" },
        { id: "install", label: "Install" },
        { id: "restart", label: "Restart" }
    ]

    function stepIndexForStatus(st) {
        if (st === "checking") return 0
        if (st === "available") return 0
        if (st === "up-to-date") return 0
        if (st === "downloading") return 1
        if (st === "validating") return 2
        if (st === "building") return 3
        if (st === "installing") return 4
        if (st === "success" || st === "rollback-completed") return 5
        return -1
    }

    readonly property int activeStepIdx: stepIndexForStatus(updateManager.status)

    Connections {
        target: updateManager
        function onStateChanged() {
            if (updateManager.status === "failed" && updateManager.logText.length > 0) {
                root.showBuildLog = true
            }
        }
    }

    // Header
    Row {
        width: parent.width
        Column {
            width: parent.width - 154
            spacing: 2
            Text {
                text: "System Update"
                color: Theme.textPrimary
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontXl
                font.weight: Font.Bold
            }
            Text {
                text: "Check latest main commit, build (-j1 ARM64), validate, and install from github.com/behkerami-sudo/Krane."
                color: Theme.textSecondary
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSm
                wrapMode: Text.WordWrap
                width: parent.width
            }
        }
        ActionButton {
            text: updateManager.status === "checking" ? "Checking…" : "Check for Updates"
            enabled: !updateManager.busy
            opacity: enabled ? 1.0 : 0.55
            anchors.verticalCenter: parent.verticalCenter
            onClicked: {
                root.confirmInstallOpen = false
                root.confirmRollbackOpen = false
                updateManager.checkForUpdates()
            }
        }
    }

    // Current vs Latest version comparison card
    Rectangle {
        width: parent.width
        implicitHeight: verCol.implicitHeight + 28
        radius: Theme.radiusLg
        color: Theme.bgCard
        border.width: 1
        border.color: updateManager.updateAvailable ? Theme.primary : Theme.borderSubtle

        Column {
            id: verCol
            anchors.fill: parent
            anchors.margins: 14
            spacing: 12

            Row {
                width: parent.width
                spacing: 12

                Column {
                    width: Math.floor((parent.width - 120) / 2)
                    spacing: 2
                    Text {
                        text: "INSTALLED"
                        color: Theme.textMuted
                        font.family: Theme.fontFamily
                        font.pixelSize: 10
                        font.weight: Font.Bold
                        font.letterSpacing: 1.0
                    }
                    Text {
                        text: updateManager.installedVersion
                        color: Theme.textPrimary
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontLg
                        font.weight: Font.Bold
                    }
                    Text {
                        text: updateManager.installedCommit.length > 0
                            ? ("Commit " + updateManager.installedCommit.slice(0, 7))
                            : "Local package / source build"
                        color: Theme.textSecondary
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontXs
                    }
                }

                Column {
                    width: Math.floor((parent.width - 120) / 2)
                    spacing: 2
                    Text {
                        text: updateManager.latestSourceType === "release"
                            ? "LATEST RELEASE"
                            : (updateManager.latestSourceType === "commit" ? "LATEST MAIN COMMIT" : "REMOTE")
                        color: Theme.textMuted
                        font.family: Theme.fontFamily
                        font.pixelSize: 10
                        font.weight: Font.Bold
                        font.letterSpacing: 1.0
                    }
                    Text {
                        text: updateManager.latestVersion.length > 0 ? updateManager.latestVersion : "Not checked"
                        color: updateManager.updateAvailable ? Theme.primary : Theme.textPrimary
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontLg
                        font.weight: Font.Bold
                    }
                    Text {
                        text: updateManager.latestCommit.length > 0
                            ? ("Commit " + updateManager.latestCommit.slice(0, 7))
                            : "Tap Check for Updates"
                        color: Theme.textSecondary
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontXs
                    }
                }

                // Status badge
                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 108
                    height: 30
                    radius: Theme.radiusSm
                    color: {
                        if (updateManager.status === "failed") return Theme.primarySoft
                        if (updateManager.status === "success" || updateManager.status === "up-to-date") return Theme.bgSurface
                        if (updateManager.updateAvailable) return Theme.tileContrastBg
                        return Theme.bgSurface
                    }
                    border.width: 1
                    border.color: updateManager.status === "failed" ? Theme.danger : Theme.borderSubtle

                    Text {
                        anchors.centerIn: parent
                        text: updateManager.statusLabel
                        color: {
                            if (updateManager.status === "failed") return Theme.danger
                            if (updateManager.updateAvailable) return Theme.tileContrastText
                            return Theme.textPrimary
                        }
                        font.family: Theme.fontFamily
                        font.pixelSize: 10
                        font.weight: Font.Bold
                        elide: Text.ElideRight
                        width: parent.width - 10
                        horizontalAlignment: Text.AlignHCenter
                    }
                }
            }

            Rectangle { width: parent.width; height: 1; color: Theme.borderSubtle }

            // Metadata row
            Row {
                width: parent.width
                spacing: 18

                Text {
                    text: "Last checked: " + updateManager.lastCheckedText
                    color: Theme.textMuted
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontXs
                }
                Text {
                    visible: updateManager.availableDiskMb >= 0
                    text: "Free disk: " + updateManager.availableDiskMb + " MB"
                    color: updateManager.availableDiskMb >= 600 ? Theme.textMuted : Theme.danger
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontXs
                    font.weight: updateManager.availableDiskMb >= 600 ? Font.Normal : Font.Bold
                }
                Text {
                    visible: updateManager.hasBackup
                    text: "Backup: " + (updateManager.backupVersion.length > 0 ? updateManager.backupVersion : "Available")
                    color: Theme.textMuted
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontXs
                }
            }

            // Missing build tools warning
            Rectangle {
                visible: updateManager.missingToolsText.length > 0
                width: parent.width
                implicitHeight: warnText.implicitHeight + 14
                radius: Theme.radiusSm
                color: Theme.primarySoft

                Text {
                    id: warnText
                    anchors.fill: parent
                    anchors.margins: 8
                    wrapMode: Text.WordWrap
                    color: Theme.danger
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontXs
                    text: "Missing build tools: " + updateManager.missingToolsText + ". Install cmake, ninja, gcc, and pkgconf to build updates."
                }
            }

            // Action buttons row
            Row {
                width: parent.width
                spacing: 8

                ActionButton {
                    visible: updateManager.canInstall && !root.confirmInstallOpen
                    text: "Download and Install"
                    active: true
                    onClicked: {
                        root.confirmRollbackOpen = false
                        root.confirmInstallOpen = true
                    }
                }

                ActionButton {
                    visible: updateManager.canCancel
                    text: "Cancel"
                    danger: true
                    onClicked: updateManager.cancelOperation()
                }

                ActionButton {
                    visible: updateManager.needsRestart
                    text: "Restart Desktop"
                    active: true
                    onClicked: updateManager.restartDesktop()
                }

                ActionButton {
                    visible: updateManager.canRollback && !root.confirmRollbackOpen
                    text: "Rollback Previous"
                    onClicked: {
                        root.confirmInstallOpen = false
                        root.confirmRollbackOpen = true
                    }
                }

                ActionButton {
                    visible: updateManager.logText.length > 0
                    text: root.showBuildLog ? "Hide Log" : "Show Log"
                    onClicked: root.showBuildLog = !root.showBuildLog
                }
            }

            // Explicit user confirmation before install (required for security)
            Rectangle {
                visible: root.confirmInstallOpen && updateManager.canInstall
                width: parent.width
                implicitHeight: confirmCol.implicitHeight + 20
                radius: Theme.radiusMd
                color: Theme.bgSurface
                border.width: 1
                border.color: Theme.primary

                Column {
                    id: confirmCol
                    anchors.fill: parent
                    anchors.margins: 10
                    spacing: 8

                    Text {
                        width: parent.width
                        wrapMode: Text.WordWrap
                        color: Theme.textPrimary
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontXs
                        text: "Download, validate, build (-j1 ARM64), and install " + updateManager.latestVersion
                            + "? Your current version will be backed up first for automatic rollback, and your widgets/config will be preserved. Administrator authentication is requested only during installation."
                    }

                    Row {
                        spacing: 8
                        ActionButton {
                            text: "Confirm & Update"
                            active: true
                            implicitHeight: 34
                            onClicked: {
                                root.confirmInstallOpen = false
                                updateManager.startDownloadAndInstall()
                            }
                        }
                        ActionButton {
                            text: "Cancel"
                            implicitHeight: 34
                            onClicked: root.confirmInstallOpen = false
                        }
                    }
                }
            }

            // Explicit user confirmation before rollback
            Rectangle {
                visible: root.confirmRollbackOpen && updateManager.canRollback
                width: parent.width
                implicitHeight: rbCol.implicitHeight + 20
                radius: Theme.radiusMd
                color: Theme.primarySoft
                border.width: 1
                border.color: Theme.danger

                Column {
                    id: rbCol
                    anchors.fill: parent
                    anchors.margins: 10
                    spacing: 8

                    Text {
                        width: parent.width
                        wrapMode: Text.WordWrap
                        color: Theme.textPrimary
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontXs
                        text: "Restore the previous backed-up version"
                            + (updateManager.backupVersion.length > 0 ? (" (" + updateManager.backupVersion + ")") : "")
                            + "? Your user configuration will remain untouched."
                    }

                    Row {
                        spacing: 8
                        ActionButton {
                            text: "Confirm Rollback"
                            danger: true
                            implicitHeight: 34
                            onClicked: {
                                root.confirmRollbackOpen = false
                                updateManager.rollbackToPrevious()
                            }
                        }
                        ActionButton {
                            text: "Cancel"
                            implicitHeight: 34
                            onClicked: root.confirmRollbackOpen = false
                        }
                    }
                }
            }
        }
    }

    // Pipeline progress card (Check → Download → Validate → Build → Install → Restart)
    Rectangle {
        width: parent.width
        implicitHeight: progCol.implicitHeight + 28
        radius: Theme.radiusLg
        color: Theme.bgCard
        border.width: 1
        border.color: Theme.borderSubtle

        Column {
            id: progCol
            anchors.fill: parent
            anchors.margins: 14
            spacing: 12

            Row {
                width: parent.width
                Text {
                    text: updateManager.statusLabel
                    color: Theme.textPrimary
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontMd
                    font.weight: Font.DemiBold
                    width: parent.width - 56
                }
                Text {
                    text: Math.round(updateManager.progress * 100) + "%"
                    color: Theme.primary
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSm
                    font.weight: Font.Bold
                    horizontalAlignment: Text.AlignRight
                    width: 56
                }
            }

            // Flat progress track
            Rectangle {
                width: parent.width
                height: 8
                radius: 4
                color: Theme.bgTrack

                Rectangle {
                    width: Math.max(updateManager.busy ? 10 : 0, parent.width * updateManager.progress)
                    height: parent.height
                    radius: 4
                    color: updateManager.status === "failed" ? Theme.danger : Theme.primary
                    Behavior on width { NumberAnimation { duration: Theme.motionActive ? 180 : 0 } }
                }
            }

            // Step timeline
            Row {
                width: parent.width
                Repeater {
                    model: root.steps
                    delegate: Column {
                        required property var modelData
                        required property int index
                        width: parent.width / root.steps.length
                        spacing: 4

                        Rectangle {
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: 10
                            height: 10
                            radius: 5
                            color: {
                                if (root.activeStepIdx > index || updateManager.status === "success") return Theme.primary
                                if (root.activeStepIdx === index) return updateManager.status === "failed" ? Theme.danger : Theme.textPrimary
                                return Theme.bgTrack
                            }
                        }

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: modelData.label
                            color: root.activeStepIdx >= index ? Theme.textPrimary : Theme.textMuted
                            font.family: Theme.fontFamily
                            font.pixelSize: 10
                            font.weight: root.activeStepIdx === index ? Font.Bold : Font.Normal
                        }
                    }
                }
            }

            Text {
                visible: updateManager.progressDetail.length > 0
                width: parent.width
                wrapMode: Text.WordWrap
                text: updateManager.progressDetail
                color: Theme.textSecondary
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontXs
            }

            // Inline error notice
            Rectangle {
                visible: updateManager.errorMessage.length > 0
                width: parent.width
                implicitHeight: errRow.implicitHeight + 14
                radius: Theme.radiusSm
                color: Theme.primarySoft

                Row {
                    id: errRow
                    anchors.fill: parent
                    anchors.margins: 8
                    spacing: 8

                    Text {
                        width: parent.width - 70
                        wrapMode: Text.WordWrap
                        text: updateManager.errorMessage
                        color: Theme.danger
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontXs
                    }
                    Text {
                        text: "Dismiss"
                        color: Theme.primary
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontXs
                        font.weight: Font.Bold
                        MouseArea {
                            anchors.fill: parent
                            anchors.margins: -6
                            cursorShape: Qt.PointingHandCursor
                            onClicked: updateManager.clearError()
                        }
                    }
                }
            }
        }
    }

    // Changelog / Release Notes card
    Rectangle {
        visible: updateManager.changelog.length > 0 || updateManager.latestSummary.length > 0
        width: parent.width
        implicitHeight: chCol.implicitHeight + 28
        radius: Theme.radiusLg
        color: Theme.bgCard
        border.width: 1
        border.color: Theme.borderSubtle

        Column {
            id: chCol
            anchors.fill: parent
            anchors.margins: 14
            spacing: 8

            Text {
                text: "CHANGELOG"
                color: Theme.textMuted
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontXs
                font.weight: Font.Bold
                font.letterSpacing: 1.1
            }

            Text {
                visible: updateManager.latestSummary.length > 0
                width: parent.width
                wrapMode: Text.WordWrap
                text: updateManager.latestSummary
                color: Theme.textPrimary
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSm
                font.weight: Font.DemiBold
            }

            Text {
                visible: updateManager.changelog.length > 0
                width: parent.width
                wrapMode: Text.WordWrap
                text: updateManager.changelog
                textFormat: Text.PlainText
                color: Theme.textSecondary
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontXs
                lineHeight: 1.35
            }
        }
    }

    // Collapsible concise activity log
    Rectangle {
        visible: root.showBuildLog && updateManager.logText.length > 0
        width: parent.width
        implicitHeight: logCol.implicitHeight + 24
        radius: Theme.radiusLg
        color: Theme.bgSurface
        border.width: 1
        border.color: Theme.borderSubtle

        Column {
            id: logCol
            anchors.fill: parent
            anchors.margins: 12
            spacing: 6

            Text {
                text: "UPDATE LOG"
                color: Theme.textMuted
                font.family: Theme.fontFamily
                font.pixelSize: 10
                font.weight: Font.Bold
                font.letterSpacing: 1.0
            }

            Text {
                width: parent.width
                wrapMode: Text.WrapAnywhere
                text: updateManager.logText
                textFormat: Text.PlainText
                color: Theme.textSecondary
                font.family: "monospace"
                font.pixelSize: 10
                lineHeight: 1.3
            }
        }
    }

    // Security summary note
    Text {
        width: parent.width
        wrapMode: Text.WordWrap
        color: Theme.textMuted
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontXs
        text: "Security: builds unprivileged with -j1 for MT8183 (~4 GB RAM), verifies official repository & archive paths, backs up the previous installation, never runs downloaded scripts, and installs only via the Polkit-protected helper."
    }
}
