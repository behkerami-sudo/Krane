#pragma once

#include <QObject>
#include <QProcess>
#include <QString>

namespace krane {

// Controlled privileged installation and rollback coordinator.
// Never runs Settings/QML as root: invokes the narrowly scoped krane-update-helper
// via pkexec with fixed arguments (zero shell command string construction).
class UpdateInstaller : public QObject {
    Q_OBJECT

public:
    explicit UpdateInstaller(QObject *parent = nullptr);
    ~UpdateInstaller() override;

    static QString helperExecutablePath();
    static bool backupExists();
    static QString previousBackupVersion();

    bool isBusy() const { return m_process != nullptr; }

    void installBuild(const QString &buildDir, const QString &version, const QString &commitSha);
    void rollback();
    bool restartDesktop(QString &errorOut);

signals:
    void logLine(const QString &line);
    void installSucceeded(const QString &installedVersion, const QString &installedCommit);
    void installFailed(const QString &errorMessage, bool rolledBack);
    void rollbackSucceeded(const QString &restoredVersion);
    void rollbackFailed(const QString &errorMessage);

private:
    enum class Action {
        None,
        Install,
        Rollback
    };

    void runHelper(Action action, const QStringList &args);

    QProcess *m_process = nullptr;
    Action m_action = Action::None;
    QString m_pendingVersion;
    QString m_pendingCommit;
    QString m_lastErrorLine;
    bool m_sawRollbackMarker = false;
};

} // namespace krane
