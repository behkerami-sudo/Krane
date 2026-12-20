#include "UpdateInstaller.h"

#include "core/CoreUtils.h"

#include <QCoreApplication>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QJsonDocument>
#include <QJsonObject>
#include <QStandardPaths>

namespace krane {

namespace {

constexpr const char *kBackupDir = "/var/lib/krane-next/backup/previous";
constexpr const char *kBackupMeta = "/var/lib/krane-next/backup/previous/backup-meta.json";

} // namespace

UpdateInstaller::UpdateInstaller(QObject *parent)
    : QObject(parent)
{
}

UpdateInstaller::~UpdateInstaller()
{
    if (m_process) {
        m_process->disconnect(this);
        m_process->deleteLater();
        m_process = nullptr;
    }
}

QString UpdateInstaller::helperExecutablePath()
{
    const QString archPrimary = QStringLiteral("/usr/lib/krane-next/krane-update-helper");
    if (QFileInfo(archPrimary).isExecutable()) return archPrimary;
    const QString libexecFallback = QStringLiteral("/usr/libexec/krane-next/krane-update-helper");
    if (QFileInfo(libexecFallback).isExecutable()) return libexecFallback;
    const QString shareFallback = QStringLiteral("/usr/share/krane-next/krane-update-helper");
    if (QFileInfo(shareFallback).isExecutable()) return shareFallback;
    return archPrimary;
}

bool UpdateInstaller::backupExists()
{
    return QFileInfo(QDir(QString::fromLatin1(kBackupDir)).filePath(QStringLiteral("krane-next"))).isExecutable();
}

QString UpdateInstaller::previousBackupVersion()
{
    QFile f(QString::fromLatin1(kBackupMeta));
    if (!f.open(QIODevice::ReadOnly)) return QString();
    const QJsonDocument doc = QJsonDocument::fromJson(f.readAll());
    f.close();
    if (!doc.isObject()) return QString();
    return doc.object().value(QStringLiteral("version")).toString().trimmed();
}

void UpdateInstaller::installBuild(const QString &buildDir, const QString &version, const QString &commitSha)
{
    if (isBusy()) {
        emit installFailed(QStringLiteral("An installation is already running."), false);
        return;
    }

    const QFileInfo dirInfo(buildDir);
    if (!dirInfo.exists() || !dirInfo.isDir() || dirInfo.isSymLink()) {
        emit installFailed(QStringLiteral("Build directory is invalid or is a symlink."), false);
        return;
    }

    const QString safeVersion = utils::isValidReleaseTag(version.toStdString()) ? version : QStringLiteral("main");
    const QString safeCommit = utils::isValidCommitSha(commitSha.toStdString()) ? commitSha : QStringLiteral("unknown");

    m_pendingVersion = safeVersion;
    m_pendingCommit = safeCommit;
    m_lastErrorLine.clear();
    m_sawRollbackMarker = false;

    runHelper(Action::Install, {
        QStringLiteral("install"),
        dirInfo.canonicalFilePath(),
        safeVersion,
        safeCommit
    });
}

void UpdateInstaller::rollback()
{
    if (isBusy()) {
        emit rollbackFailed(QStringLiteral("Another install or rollback operation is running."));
        return;
    }
    if (!backupExists()) {
        emit rollbackFailed(QStringLiteral("No previous backup is available for rollback."));
        return;
    }

    m_lastErrorLine.clear();
    m_sawRollbackMarker = false;
    runHelper(Action::Rollback, {QStringLiteral("rollback")});
}

void UpdateInstaller::runHelper(Action action, const QStringList &args)
{
    const QString helper = helperExecutablePath();
    if (!QFileInfo(helper).isExecutable()) {
        const QString msg = QStringLiteral("Update helper not installed at %1.").arg(helper);
        if (action == Action::Install) emit installFailed(msg, false);
        else emit rollbackFailed(msg);
        return;
    }

    const QString pkexec = QStandardPaths::findExecutable(QStringLiteral("pkexec"));
    if (pkexec.isEmpty()) {
        const QString msg = QStringLiteral("Polkit (pkexec) is required for privileged installation.");
        if (action == Action::Install) emit installFailed(msg, false);
        else emit rollbackFailed(msg);
        return;
    }

    m_action = action;
    m_process = new QProcess(this);
    m_process->setProcessChannelMode(QProcess::SeparateChannels);

    connect(m_process, &QProcess::readyReadStandardOutput, this, [this]() {
        if (!m_process) return;
        const QString text = QString::fromUtf8(m_process->readAllStandardOutput());
        for (const QString &raw : text.split(QLatin1Char('\n'), Qt::SkipEmptyParts)) {
            const QString line = raw.trimmed();
            if (line.isEmpty()) continue;
            if (line.contains(QStringLiteral("[ROLLBACK_COMPLETED]"))) {
                m_sawRollbackMarker = true;
            }
            emit logLine(line.left(180));
        }
    });

    connect(m_process, &QProcess::readyReadStandardError, this, [this]() {
        if (!m_process) return;
        const QString text = QString::fromUtf8(m_process->readAllStandardError());
        for (const QString &raw : text.split(QLatin1Char('\n'), Qt::SkipEmptyParts)) {
            const QString line = raw.trimmed();
            if (line.isEmpty()) continue;
            if (line.contains(QStringLiteral("[ROLLBACK_COMPLETED]"))) {
                m_sawRollbackMarker = true;
            }
            m_lastErrorLine = line.left(220);
            emit logLine(line.left(180));
        }
    });

    connect(m_process, QOverload<int, QProcess::ExitStatus>::of(&QProcess::finished),
            this, [this](int exitCode, QProcess::ExitStatus exitStatus) {
        const Action doneAction = m_action;
        m_action = Action::None;
        if (m_process) {
            m_process->deleteLater();
            m_process = nullptr;
        }

        const bool ok = (exitStatus == QProcess::NormalExit && exitCode == 0);
        if (doneAction == Action::Install) {
            if (ok) {
                emit installSucceeded(m_pendingVersion, m_pendingCommit);
            } else {
                const QString reason = (exitCode == 126 || exitCode == 127)
                    ? QStringLiteral("Authorization was cancelled or denied.")
                    : (m_lastErrorLine.isEmpty() ? QStringLiteral("Installer exited with code %1.").arg(exitCode) : m_lastErrorLine);
                emit installFailed(reason, m_sawRollbackMarker);
            }
        } else if (doneAction == Action::Rollback) {
            if (ok) {
                emit rollbackSucceeded(previousBackupVersion());
            } else {
                const QString reason = (exitCode == 126 || exitCode == 127)
                    ? QStringLiteral("Authorization was cancelled or denied.")
                    : (m_lastErrorLine.isEmpty() ? QStringLiteral("Rollback exited with code %1.").arg(exitCode) : m_lastErrorLine);
                emit rollbackFailed(reason);
            }
        }
    });

    QStringList execArgs;
    execArgs.append(helper);
    execArgs.append(args);
    m_process->start(pkexec, execArgs);
}

bool UpdateInstaller::restartDesktop(QString &errorOut)
{
    const QString bin = QStringLiteral("/usr/bin/krane-next");
    if (!QFileInfo(bin).isExecutable()) {
        errorOut = QStringLiteral("Updated binary not found at /usr/bin/krane-next.");
        return false;
    }

    // Spawn the newly installed shell detached after a brief delay so this process exits cleanly first.
    const QString sh = QStandardPaths::findExecutable(QStringLiteral("sh"));
    if (!sh.isEmpty()) {
        const bool started = QProcess::startDetached(
            sh,
            {QStringLiteral("-c"), QStringLiteral("sleep 0.6 && exec \"$1\""), QStringLiteral("krane-restart"), bin}
        );
        if (!started) {
            errorOut = QStringLiteral("Failed to launch updated Krane Next instance.");
            return false;
        }
        QCoreApplication::quit();
        return true;
    }

    errorOut = QStringLiteral("System shell unavailable to restart desktop.");
    return false;
}

} // namespace krane
