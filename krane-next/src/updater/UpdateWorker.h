#pragma once

#include <QObject>
#include <QProcess>
#include <QString>
#include <QStringList>

namespace krane {

// Runs safe extraction, repository verification, single-job (-j1) ARM64 build,
// and validation checks without touching the currently installed shell files.
class UpdateWorker : public QObject {
    Q_OBJECT

public:
    explicit UpdateWorker(QObject *parent = nullptr);
    ~UpdateWorker() override;

    static constexpr qint64 kMinRequiredDiskMb = 600;

    bool isBusy() const;
    QString stagingRoot() const;
    QString lastBuildDir() const { return m_buildDir; }
    QString lastSourceDir() const { return m_sourceDir; }

    static qint64 availableDiskMb(const QString &path);
    static QStringList missingBuildTools();

    void startBuildFromArchive(const QString &archivePath, const QString &versionTag);
    void cancel();
    bool cleanupStaging();

signals:
    void stageChanged(const QString &stage, double progress, const QString &detail);
    void logLine(const QString &line);
    void buildSucceeded(const QString &buildDir, const QString &sourceDir);
    void buildFailed(const QString &errorMessage, bool cancelled);

private:
    enum class Step {
        Idle,
        ListArchive,
        ExtractArchive,
        ConfigureCmake,
        BuildNinja,
        RunTests,
        RunQmlLint
    };

    void runStep(Step step, const QString &program, const QStringList &args);
    void processOutputChunk(const QByteArray &data, bool isStderr, bool flush = false);
    static bool isErrorDiagnosticLine(const QString &line);
    void finishFailure(const QString &message, bool cancelled = false);
    bool verifyArchiveEntries(const QByteArray &tarListOutput, QString &errorOut) const;
    QString locateKraneSourceDir(const QString &extractDir) const;
    bool verifyRepositoryContents(const QString &srcDir, QString &errorOut) const;
    bool verifyBuiltBinary(const QString &buildDir, QString &errorOut) const;
    void parseBuildProgress(const QString &line);

    QProcess *m_process = nullptr;
    Step m_step = Step::Idle;
    bool m_cancelled = false;
    QString m_archivePath;
    QString m_extractDir;
    QString m_sourceDir;
    QString m_buildDir;
    QString m_versionTag;
    QByteArray m_stdoutBuffer;
    QByteArray m_stdoutLineBuf;
    QByteArray m_stderrLineBuf;
    QString m_lastErrorLine;
    QStringList m_errorSummaryLines;
};

} // namespace krane
