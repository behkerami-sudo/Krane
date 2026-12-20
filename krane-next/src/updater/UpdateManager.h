#pragma once

#include "updater/GitHubClient.h"
#include "updater/UpdateInstaller.h"
#include "updater/UpdateWorker.h"

#include <QObject>
#include <QString>
#include <QStringList>

namespace krane {

// High-level state coordinator for Krane Next's built-in GitHub updater.
// Exposes zero root privileges to QML; enforces explicit confirmation before install/rollback.
class UpdateManager : public QObject {
    Q_OBJECT

    Q_PROPERTY(QString repoUrl READ repoUrl CONSTANT)
    Q_PROPERTY(QString installedVersion READ installedVersion NOTIFY stateChanged)
    Q_PROPERTY(QString installedCommit READ installedCommit NOTIFY stateChanged)
    Q_PROPERTY(QString latestVersion READ latestVersion NOTIFY stateChanged)
    Q_PROPERTY(QString latestCommit READ latestCommit NOTIFY stateChanged)
    Q_PROPERTY(QString latestSourceType READ latestSourceType NOTIFY stateChanged)
    Q_PROPERTY(QString latestSummary READ latestSummary NOTIFY stateChanged)
    Q_PROPERTY(QString changelog READ changelog NOTIFY stateChanged)
    Q_PROPERTY(QString lastCheckedText READ lastCheckedText NOTIFY stateChanged)

    Q_PROPERTY(QString status READ status NOTIFY stateChanged)
    Q_PROPERTY(QString statusLabel READ statusLabel NOTIFY stateChanged)
    Q_PROPERTY(double progress READ progress NOTIFY progressChanged)
    Q_PROPERTY(QString progressDetail READ progressDetail NOTIFY progressChanged)
    Q_PROPERTY(QString errorMessage READ errorMessage NOTIFY stateChanged)
    Q_PROPERTY(QString logText READ logText NOTIFY logChanged)

    Q_PROPERTY(bool updateAvailable READ updateAvailable NOTIFY stateChanged)
    Q_PROPERTY(bool busy READ busy NOTIFY stateChanged)
    Q_PROPERTY(bool canCancel READ canCancel NOTIFY stateChanged)
    Q_PROPERTY(bool canInstall READ canInstall NOTIFY stateChanged)
    Q_PROPERTY(bool canRollback READ canRollback NOTIFY stateChanged)
    Q_PROPERTY(bool needsRestart READ needsRestart NOTIFY stateChanged)
    Q_PROPERTY(bool hasBackup READ hasBackup NOTIFY stateChanged)
    Q_PROPERTY(QString backupVersion READ backupVersion NOTIFY stateChanged)
    Q_PROPERTY(qint64 availableDiskMb READ availableDiskMb NOTIFY stateChanged)
    Q_PROPERTY(QString missingToolsText READ missingToolsText NOTIFY stateChanged)

public:
    explicit UpdateManager(QObject *parent = nullptr);

    QString repoUrl() const { return QString::fromLatin1(GitHubClient::kRepoHtmlUrl); }
    QString installedVersion() const { return m_installedVersion; }
    QString installedCommit() const { return m_installedCommit; }
    QString latestVersion() const { return m_latestInfo.version; }
    QString latestCommit() const { return m_latestInfo.commitSha; }
    QString latestSourceType() const { return m_latestInfo.valid ? (m_latestInfo.isRelease ? QStringLiteral("release") : QStringLiteral("commit")) : QString(); }
    QString latestSummary() const { return m_latestInfo.summary; }
    QString changelog() const { return m_latestInfo.changelog; }
    QString lastCheckedText() const;

    QString status() const { return m_status; }
    QString statusLabel() const;
    double progress() const { return m_progress; }
    QString progressDetail() const { return m_progressDetail; }
    QString errorMessage() const { return m_errorMessage; }
    QString logText() const { return m_logLines.join(QLatin1Char('\n')); }

    bool updateAvailable() const { return m_updateAvailable; }
    bool busy() const;
    bool canCancel() const;
    bool canInstall() const;
    bool canRollback() const;
    bool needsRestart() const { return m_needsRestart; }
    bool hasBackup() const { return m_hasBackup; }
    QString backupVersion() const { return m_backupVersion; }
    qint64 availableDiskMb() const { return m_availableDiskMb; }
    QString missingToolsText() const { return m_missingToolsText; }

    Q_INVOKABLE void checkForUpdates();
    Q_INVOKABLE void startDownloadAndInstall();
    Q_INVOKABLE void cancelOperation();
    Q_INVOKABLE void rollbackToPrevious();
    Q_INVOKABLE void restartDesktop();
    Q_INVOKABLE void clearError();
    Q_INVOKABLE void refreshEnvironmentInfo();

signals:
    void stateChanged();
    void progressChanged();
    void logChanged();
    void notificationRequested(const QString &title, const QString &body, const QString &icon);

private:
    QString stateFilePath() const;
    void loadState();
    void saveState() const;
    void setStatus(const QString &status, double progress = -1.0, const QString &detail = QString());
    void appendLog(const QString &line);
    void refreshBackupState();
    void loadInstalledMetadata();

    GitHubClient m_client;
    UpdateWorker m_worker;
    UpdateInstaller m_installer;

    QString m_installedVersion;
    QString m_installedCommit;
    RemoteUpdateInfo m_latestInfo;
    qint64 m_lastCheckedMs = 0;

    QString m_status = QStringLiteral("idle");
    double m_progress = 0.0;
    QString m_progressDetail;
    QString m_errorMessage;
    QStringList m_logLines;

    bool m_updateAvailable = false;
    bool m_needsRestart = false;
    bool m_hasBackup = false;
    QString m_backupVersion;
    qint64 m_availableDiskMb = -1;
    QString m_missingToolsText;
    QString m_pendingArchivePath;
};

} // namespace krane
