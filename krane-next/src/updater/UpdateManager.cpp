#include "UpdateManager.h"

#include "core/CoreUtils.h"

#include <QCoreApplication>
#include <QDateTime>
#include <QDir>
#include <QFile>
#include <QJsonDocument>
#include <QJsonObject>
#include <QSaveFile>
#include <QStandardPaths>

namespace krane {

namespace {

constexpr int kMaxLogLines = 120;
constexpr const char *kSystemBuildInfoPath = "/usr/share/krane-next/build-info.json";

QString formatMegabytes(qint64 bytes)
{
    if (bytes <= 0) return QStringLiteral("0 MB");
    const double mb = static_cast<double>(bytes) / (1024.0 * 1024.0);
    return QString::number(mb, 'f', mb < 10.0 ? 1 : 0) + QStringLiteral(" MB");
}

} // namespace

UpdateManager::UpdateManager(QObject *parent)
    : QObject(parent)
{
    m_installedVersion = QCoreApplication::applicationVersion();
    if (m_installedVersion.isEmpty()) {
        m_installedVersion = QStringLiteral("0.2.0");
    }

    loadInstalledMetadata();
    loadState();
    refreshBackupState();
    refreshEnvironmentInfo();

    // Wire GitHubClient signals
    connect(&m_client, &GitHubClient::checkFinished, this, [this](const RemoteUpdateInfo &info) {
        m_latestInfo = info;
        m_lastCheckedMs = QDateTime::currentMSecsSinceEpoch();
        m_errorMessage.clear();

        m_updateAvailable = utils::isRemoteNewer(
            m_installedVersion.toStdString(),
            m_installedCommit.toStdString(),
            info.version.toStdString(),
            info.commitSha.toStdString(),
            info.isRelease
        );

        saveState();

        if (m_updateAvailable) {
            appendLog(QStringLiteral("Update available: %1 (%2)")
                          .arg(info.version, info.isRelease ? QStringLiteral("stable release") : QStringLiteral("main commit")));
            setStatus(QStringLiteral("available"), 0.0,
                      QStringLiteral("%1 is ready to download and build.").arg(info.version));
        } else {
            appendLog(QStringLiteral("Up to date (%1)").arg(info.version));
            setStatus(QStringLiteral("up-to-date"), 0.0,
                      QStringLiteral("Installed version matches GitHub (%1).").arg(info.version));
        }
        emit stateChanged();
    });

    connect(&m_client, &GitHubClient::checkFailed, this, [this](const QString &err) {
        m_errorMessage = err;
        appendLog(QStringLiteral("Check failed: %1").arg(err));
        setStatus(QStringLiteral("failed"), 0.0, err);
    });

    connect(&m_client, &GitHubClient::downloadProgress, this, [this](qint64 recvd, qint64 total) {
        if (total > 0) {
            const double frac = qBound(0.0, static_cast<double>(recvd) / static_cast<double>(total), 1.0);
            m_progress = 0.05 + frac * 0.28; // Map download into 5%..33%
            m_progressDetail = QStringLiteral("Downloading %1 / %2")
                .arg(formatMegabytes(recvd), formatMegabytes(total));
        } else {
            m_progress = 0.18;
            m_progressDetail = QStringLiteral("Downloading %1…").arg(formatMegabytes(recvd));
        }
        emit progressChanged();
    });

    connect(&m_client, &GitHubClient::downloadFinished, this, [this](const QString &savedPath, const QString &sha256, qint64 totalBytes) {
        m_pendingArchivePath = savedPath;
        appendLog(QStringLiteral("Downloaded %1 (SHA-256: %2…)")
                      .arg(formatMegabytes(totalBytes), sha256.left(12)));
        setStatus(QStringLiteral("validating"), 0.34, QStringLiteral("Download verified; preparing build…"));
        m_worker.startBuildFromArchive(savedPath, m_latestInfo.version);
    });

    connect(&m_client, &GitHubClient::downloadFailed, this, [this](const QString &err, bool cancelled) {
        m_pendingArchivePath.clear();
        if (cancelled) {
            m_errorMessage.clear();
            appendLog(QStringLiteral("Download cancelled."));
            setStatus(m_updateAvailable ? QStringLiteral("available") : QStringLiteral("idle"),
                      0.0, QStringLiteral("Download cancelled."));
        } else {
            m_errorMessage = err;
            appendLog(QStringLiteral("Download failed: %1").arg(err));
            setStatus(QStringLiteral("failed"), 0.0, err);
        }
    });

    // Wire UpdateWorker signals
    connect(&m_worker, &UpdateWorker::stageChanged, this, [this](const QString &stage, double prog, const QString &detail) {
        setStatus(stage, prog, detail);
    });

    connect(&m_worker, &UpdateWorker::logLine, this, &UpdateManager::appendLog);

    connect(&m_worker, &UpdateWorker::buildSucceeded, this, [this](const QString &buildDir, const QString &) {
        appendLog(QStringLiteral("Validation passed. Requesting administrator approval to install…"));
        setStatus(QStringLiteral("installing"), 0.92, QStringLiteral("Waiting for authorization to install…"));
        m_installer.installBuild(buildDir, m_latestInfo.version, m_latestInfo.commitSha);
    });

    connect(&m_worker, &UpdateWorker::buildFailed, this, [this](const QString &err, bool cancelled) {
        if (!m_pendingArchivePath.isEmpty()) {
            QFile::remove(m_pendingArchivePath);
            m_pendingArchivePath.clear();
        }
        if (cancelled) {
            m_errorMessage.clear();
            appendLog(QStringLiteral("Build cancelled. Working installation untouched."));
            setStatus(m_updateAvailable ? QStringLiteral("available") : QStringLiteral("idle"),
                      0.0, QStringLiteral("Build cancelled."));
        } else {
            m_errorMessage = err;
            appendLog(QStringLiteral("Build/validation failed: %1").arg(err));
            setStatus(QStringLiteral("failed"), 0.0, QStringLiteral("Previous working version was untouched."));
            emit notificationRequested(QStringLiteral("Update Failed"), err, QStringLiteral("dialog-error"));
        }
    });

    // Wire UpdateInstaller signals
    connect(&m_installer, &UpdateInstaller::logLine, this, &UpdateManager::appendLog);

    connect(&m_installer, &UpdateInstaller::installSucceeded, this, [this](const QString &ver, const QString &commit) {
        m_installedVersion = ver;
        m_installedCommit = commit;
        m_updateAvailable = false;
        m_needsRestart = true;
        m_errorMessage.clear();
        refreshBackupState();
        saveState();
        m_worker.cleanupStaging();
        appendLog(QStringLiteral("Installed and verified %1.").arg(ver));
        setStatus(QStringLiteral("success"), 1.0, QStringLiteral("Restart desktop to activate %1.").arg(ver));
        emit notificationRequested(QStringLiteral("Update Successful"),
                                   QStringLiteral("Krane Next %1 installed. Restart desktop to apply.").arg(ver),
                                   QStringLiteral("system-software-update"));
    });

    connect(&m_installer, &UpdateInstaller::installFailed, this, [this](const QString &err, bool rolledBack) {
        m_errorMessage = err;
        refreshBackupState();
        if (rolledBack) {
            appendLog(QStringLiteral("Install failed; automatic rollback restored the previous version."));
            setStatus(QStringLiteral("rollback-completed"), 0.0,
                      QStringLiteral("Automatic rollback completed: %1").arg(err));
            emit notificationRequested(QStringLiteral("Rollback Completed"),
                                       QStringLiteral("Update failed and previous version was restored."),
                                       QStringLiteral("dialog-warning"));
        } else {
            appendLog(QStringLiteral("Install failed: %1").arg(err));
            setStatus(QStringLiteral("failed"), 0.0, err);
            emit notificationRequested(QStringLiteral("Install Failed"), err, QStringLiteral("dialog-error"));
        }
    });

    connect(&m_installer, &UpdateInstaller::rollbackSucceeded, this, [this](const QString &restoredVer) {
        if (!restoredVer.isEmpty()) {
            m_installedVersion = restoredVer;
        }
        m_needsRestart = true;
        m_errorMessage.clear();
        refreshBackupState();
        saveState();
        appendLog(QStringLiteral("Rollback completed. Restored %1.").arg(m_installedVersion));
        setStatus(QStringLiteral("rollback-completed"), 1.0,
                  QStringLiteral("Previous version restored. Restart desktop to apply."));
    });

    connect(&m_installer, &UpdateInstaller::rollbackFailed, this, [this](const QString &err) {
        m_errorMessage = err;
        appendLog(QStringLiteral("Rollback failed: %1").arg(err));
        setStatus(QStringLiteral("failed"), 0.0, err);
    });
}

QString UpdateManager::statusLabel() const
{
    if (m_status == QStringLiteral("checking")) return QStringLiteral("Checking for updates");
    if (m_status == QStringLiteral("available")) return QStringLiteral("Update available");
    if (m_status == QStringLiteral("up-to-date")) return QStringLiteral("Up to date");
    if (m_status == QStringLiteral("downloading")) return QStringLiteral("Downloading");
    if (m_status == QStringLiteral("validating")) return QStringLiteral("Validating");
    if (m_status == QStringLiteral("building")) return QStringLiteral("Building");
    if (m_status == QStringLiteral("installing")) return QStringLiteral("Installing");
    if (m_status == QStringLiteral("success")) return QStringLiteral("Update successful");
    if (m_status == QStringLiteral("rollback-completed")) return QStringLiteral("Rollback completed");
    if (m_status == QStringLiteral("failed")) return QStringLiteral("Update failed");
    return QStringLiteral("Ready");
}

QString UpdateManager::lastCheckedText() const
{
    if (m_lastCheckedMs <= 0) return QStringLiteral("Never checked");
    return QDateTime::fromMSecsSinceEpoch(m_lastCheckedMs).toString(QStringLiteral("MMM d, yyyy · hh:mm"));
}

bool UpdateManager::busy() const
{
    return m_client.isBusy() || m_worker.isBusy() || m_installer.isBusy();
}

bool UpdateManager::canCancel() const
{
    return m_client.isBusy() || m_worker.isBusy();
}

bool UpdateManager::canInstall() const
{
    return !busy() && m_latestInfo.valid && m_updateAvailable && !m_latestInfo.downloadUrl.isEmpty();
}

bool UpdateManager::canRollback() const
{
    return !busy() && m_hasBackup;
}

void UpdateManager::checkForUpdates()
{
    if (busy()) return;
    refreshEnvironmentInfo();
    refreshBackupState();
    m_errorMessage.clear();
    m_needsRestart = false;
    setStatus(QStringLiteral("checking"), 0.0, QStringLiteral("Querying GitHub repository…"));
    appendLog(QStringLiteral("Checking %1 for updates…").arg(repoUrl()));
    m_client.checkLatestUpdate();
}

void UpdateManager::startDownloadAndInstall()
{
    if (!canInstall()) return;

    refreshEnvironmentInfo();
    if (!m_missingToolsText.isEmpty()) {
        m_errorMessage = QStringLiteral("Missing required build tools: %1").arg(m_missingToolsText);
        setStatus(QStringLiteral("failed"), 0.0, m_errorMessage);
        return;
    }

    if (m_availableDiskMb >= 0 && !utils::hasSufficientDiskSpaceMb(m_availableDiskMb, UpdateWorker::kMinRequiredDiskMb)) {
        m_errorMessage = QStringLiteral("Low disk space (%1 MB free; %2 MB required).")
                             .arg(m_availableDiskMb)
                             .arg(UpdateWorker::kMinRequiredDiskMb);
        setStatus(QStringLiteral("failed"), 0.0, m_errorMessage);
        return;
    }

    m_errorMessage.clear();
    m_needsRestart = false;
    m_logLines.clear();
    emit logChanged();

    if (!m_worker.cleanupStaging()) {
        m_errorMessage = QStringLiteral("Could not clean previous updater cache directory: %1").arg(m_worker.stagingRoot());
        appendLog(m_errorMessage);
        setStatus(QStringLiteral("failed"), 0.0, m_errorMessage);
        return;
    }
    const QString root = m_worker.stagingRoot();
    if (!QDir().mkpath(root)) {
        m_errorMessage = QStringLiteral("Could not create updater cache directory.");
        setStatus(QStringLiteral("failed"), 0.0, m_errorMessage);
        return;
    }
    const QString shortSha = m_latestInfo.commitSha.left(7).isEmpty() ? QStringLiteral("latest") : m_latestInfo.commitSha.left(7);
    const QString archivePath = QDir(root).filePath(
        QStringLiteral("krane-update-%1-%2.tar.gz").arg(shortSha).arg(QDateTime::currentMSecsSinceEpoch())
    );
    m_pendingArchivePath = archivePath;

    setStatus(QStringLiteral("downloading"), 0.05, QStringLiteral("Connecting to GitHub…"));
    appendLog(QStringLiteral("Downloading %1 (commit %2) from official repository (no cache)…")
                  .arg(m_latestInfo.version, m_latestInfo.commitSha.isEmpty() ? QStringLiteral("unknown") : m_latestInfo.commitSha));
    appendLog(QStringLiteral("Source URL: %1").arg(m_latestInfo.downloadUrl));
    m_client.downloadTarball(m_latestInfo.downloadUrl, archivePath);
}

void UpdateManager::cancelOperation()
{
    if (m_client.isBusy()) {
        m_client.cancel();
    } else if (m_worker.isBusy()) {
        m_worker.cancel();
    }
}

void UpdateManager::rollbackToPrevious()
{
    if (!canRollback()) return;
    m_errorMessage.clear();
    appendLog(QStringLiteral("Requesting administrator approval to restore previous version…"));
    setStatus(QStringLiteral("installing"), 0.5, QStringLiteral("Restoring previous backup…"));
    m_installer.rollback();
}

void UpdateManager::restartDesktop()
{
    QString err;
    if (!m_installer.restartDesktop(err)) {
        m_errorMessage = err;
        appendLog(QStringLiteral("Restart failed: %1").arg(err));
        emit stateChanged();
    }
}

void UpdateManager::clearError()
{
    if (m_errorMessage.isEmpty()) return;
    m_errorMessage.clear();
    emit stateChanged();
}

void UpdateManager::refreshEnvironmentInfo()
{
    m_availableDiskMb = UpdateWorker::availableDiskMb(m_worker.stagingRoot());
    const QStringList missing = UpdateWorker::missingBuildTools();
    m_missingToolsText = missing.join(QStringLiteral(", "));
    emit stateChanged();
}

void UpdateManager::refreshBackupState()
{
    m_hasBackup = UpdateInstaller::backupExists();
    m_backupVersion = m_hasBackup ? UpdateInstaller::previousBackupVersion() : QString();
    emit stateChanged();
}

void UpdateManager::setStatus(const QString &status, double progress, const QString &detail)
{
    m_status = status;
    if (progress >= 0.0) {
        m_progress = qBound(0.0, progress, 1.0);
    }
    if (!detail.isEmpty()) {
        m_progressDetail = detail;
    }
    emit stateChanged();
    emit progressChanged();
}

void UpdateManager::appendLog(const QString &line)
{
    const QString stamp = QDateTime::currentDateTime().toString(QStringLiteral("hh:mm:ss"));
    m_logLines.append(QStringLiteral("[%1] %2").arg(stamp, line));
    while (m_logLines.size() > kMaxLogLines) {
        m_logLines.removeFirst();
    }
    emit logChanged();
}

QString UpdateManager::stateFilePath() const
{
    QString cfgDir = QStandardPaths::writableLocation(QStandardPaths::ConfigLocation);
    if (cfgDir.isEmpty()) {
        cfgDir = QDir::homePath() + QStringLiteral("/.config");
    }
    const QString dirPath = QDir(cfgDir).filePath(QStringLiteral("krane-next"));
    QDir().mkpath(dirPath);
    return QDir(dirPath).filePath(QStringLiteral("update-state.json"));
}

void UpdateManager::loadInstalledMetadata()
{
    QFile f(QString::fromLatin1(kSystemBuildInfoPath));
    if (!f.open(QIODevice::ReadOnly)) return;
    const QJsonDocument doc = QJsonDocument::fromJson(f.readAll());
    f.close();
    if (!doc.isObject()) return;
    const QJsonObject obj = doc.object();
    const QString ver = obj.value(QStringLiteral("version")).toString().trimmed();
    const QString commit = obj.value(QStringLiteral("commit")).toString().trimmed();
    if (!ver.isEmpty()) m_installedVersion = ver;
    if (utils::isValidCommitSha(commit.toStdString())) m_installedCommit = commit;
}

void UpdateManager::loadState()
{
    QFile f(stateFilePath());
    if (!f.open(QIODevice::ReadOnly)) return;
    const QJsonDocument doc = QJsonDocument::fromJson(f.readAll());
    f.close();
    if (!doc.isObject()) return;
    const QJsonObject obj = doc.object();
    m_lastCheckedMs = obj.value(QStringLiteral("lastCheckedMs")).toVariant().toLongLong();
    if (m_installedCommit.isEmpty()) {
        const QString savedCommit = obj.value(QStringLiteral("installedCommit")).toString().trimmed();
        if (utils::isValidCommitSha(savedCommit.toStdString())) {
            m_installedCommit = savedCommit;
        }
    }
}

void UpdateManager::saveState() const
{
    QJsonObject obj;
    obj.insert(QStringLiteral("installedVersion"), m_installedVersion);
    obj.insert(QStringLiteral("installedCommit"), m_installedCommit);
    obj.insert(QStringLiteral("lastCheckedMs"), m_lastCheckedMs);

    QSaveFile f(stateFilePath());
    if (!f.open(QIODevice::WriteOnly | QIODevice::Truncate)) return;
    f.write(QJsonDocument(obj).toJson(QJsonDocument::Indented));
    f.commit();
}

} // namespace krane
