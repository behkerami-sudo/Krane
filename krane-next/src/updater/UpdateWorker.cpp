#include "UpdateWorker.h"

#include "core/CoreUtils.h"

#include <QCoreApplication>
#include <QDateTime>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QRegularExpression>
#include <QStandardPaths>
#include <QStorageInfo>
#include <QTimer>

namespace krane {

namespace {

bool isElfBinary(const QString &path)
{
    QFile f(path);
    if (!f.open(QIODevice::ReadOnly)) return false;
    const QByteArray magic = f.read(4);
    f.close();
    return magic.size() == 4
        && magic.at(0) == '\x7f'
        && magic.at(1) == 'E'
        && magic.at(2) == 'L'
        && magic.at(3) == 'F';
}

QString sanitizeTagForPath(const QString &tag)
{
    QString safe;
    safe.reserve(tag.size());
    for (const QChar c : tag) {
        if (c.isLetterOrNumber() || c == QLatin1Char('.') || c == QLatin1Char('-') || c == QLatin1Char('_')) {
            safe.append(c);
        } else {
            safe.append(QLatin1Char('-'));
        }
    }
    if (safe.isEmpty() || !utils::isSafeBuildDirName(safe.toStdString())) {
        return QStringLiteral("update");
    }
    return safe.left(40);
}

QString findQmlLintBinary()
{
    const QString direct = QStringLiteral("/usr/lib/qt6/bin/qmllint");
    if (QFileInfo(direct).isExecutable()) return direct;
    QString pathHit = QStandardPaths::findExecutable(QStringLiteral("qmllint6"));
    if (!pathHit.isEmpty()) return pathHit;
    return QStandardPaths::findExecutable(QStringLiteral("qmllint"));
}

} // namespace

UpdateWorker::UpdateWorker(QObject *parent)
    : QObject(parent)
{
}

UpdateWorker::~UpdateWorker()
{
    cancel();
}

bool UpdateWorker::isBusy() const
{
    return m_step != Step::Idle;
}

QString UpdateWorker::stagingRoot() const
{
    QString cacheBase = QStandardPaths::writableLocation(QStandardPaths::CacheLocation);
    if (cacheBase.isEmpty()) {
        cacheBase = QDir::homePath() + QStringLiteral("/.cache/krane-next");
    }
    return QDir(cacheBase).filePath(QStringLiteral("updater"));
}

qint64 UpdateWorker::availableDiskMb(const QString &path)
{
    QString probe = path;
    while (!probe.isEmpty() && !QDir(probe).exists()) {
        const QString parent = QFileInfo(probe).absolutePath();
        if (parent == probe) break;
        probe = parent;
    }
    QStorageInfo storage(probe.isEmpty() ? QDir::homePath() : probe);
    if (!storage.isValid() || !storage.isReady()) return -1;
    return storage.bytesAvailable() / (1024LL * 1024LL);
}

QStringList UpdateWorker::missingBuildTools()
{
    QStringList missing;
    static const QStringList required = {
        QStringLiteral("tar"),
        QStringLiteral("cmake"),
        QStringLiteral("ninja"),
        QStringLiteral("pkg-config"),
    };
    for (const QString &tool : required) {
        if (QStandardPaths::findExecutable(tool).isEmpty()) {
            missing.append(tool);
        }
    }
    if (QStandardPaths::findExecutable(QStringLiteral("g++")).isEmpty()
        && QStandardPaths::findExecutable(QStringLiteral("c++")).isEmpty()) {
        missing.append(QStringLiteral("g++"));
    }
    return missing;
}

bool UpdateWorker::cleanupStaging()
{
    if (isBusy()) return false;
    QDir root(stagingRoot());
    if (!root.exists()) {
        return true;
    }
    return root.removeRecursively();
}

void UpdateWorker::cancel()
{
    if (m_step == Step::Idle) return;
    m_cancelled = true;
    if (m_process && m_process->state() != QProcess::NotRunning) {
        emit logLine(QStringLiteral("Cancelling active step…"));
        m_process->terminate();
        QProcess *proc = m_process;
        QTimer::singleShot(1500, this, [proc]() {
            if (proc && proc->state() != QProcess::NotRunning) {
                proc->kill();
            }
        });
    } else {
        finishFailure(QStringLiteral("Update cancelled by user."), true);
    }
}

void UpdateWorker::startBuildFromArchive(const QString &archivePath, const QString &versionTag)
{
    if (isBusy()) {
        emit buildFailed(QStringLiteral("Another update build is already in progress."), false);
        return;
    }

    const QStringList missing = missingBuildTools();
    if (!missing.isEmpty()) {
        emit buildFailed(QStringLiteral("Missing required build tools: %1").arg(missing.join(QStringLiteral(", "))), false);
        return;
    }

    const QString rootPath = stagingRoot();
    QDir().mkpath(rootPath);
    const qint64 freeMb = availableDiskMb(rootPath);
    if (freeMb >= 0 && !utils::hasSufficientDiskSpaceMb(freeMb, kMinRequiredDiskMb)) {
        emit buildFailed(QStringLiteral("Insufficient disk space (%1 MB free, need at least %2 MB).")
                             .arg(freeMb)
                             .arg(kMinRequiredDiskMb),
                         false);
        return;
    }

    if (!QFileInfo::exists(archivePath)) {
        emit buildFailed(QStringLiteral("Downloaded archive not found."), false);
        return;
    }

    m_cancelled = false;
    m_archivePath = archivePath;
    m_versionTag = sanitizeTagForPath(versionTag);
    const QString uniqueSuffix = QStringLiteral("%1-%2").arg(m_versionTag).arg(QDateTime::currentMSecsSinceEpoch());
    m_lastErrorLine.clear();
    m_errorSummaryLines.clear();
    m_extractDir = QDir(rootPath).filePath(QStringLiteral("src-%1").arg(uniqueSuffix));
    m_buildDir = QDir(rootPath).filePath(QStringLiteral("build-%1").arg(uniqueSuffix));
    m_sourceDir.clear();

    // Remove all stale extracted sources, build caches, and old tarballs (except the active download)
    // so previous runs or manually modified cache folders can never pollute the build.
    const QString activeArchiveAbs = QFileInfo(m_archivePath).absoluteFilePath();
    const QDir rootDir(rootPath);
    const QFileInfoList staleEntries = rootDir.entryInfoList(
        QDir::Dirs | QDir::Files | QDir::NoDotAndDotDot
    );
    for (const QFileInfo &fi : staleEntries) {
        if (fi.absoluteFilePath() == activeArchiveAbs) continue;
        if (fi.isDir() && !fi.isSymLink()) {
            if (!QDir(fi.absoluteFilePath()).removeRecursively()) {
                emit buildFailed(QStringLiteral("Could not clean stale staging directory: %1").arg(fi.fileName()), false);
                return;
            }
        } else if (fi.fileName().startsWith(QStringLiteral("krane-update")) || fi.isSymLink()) {
            if (!QFile::remove(fi.absoluteFilePath())) {
                emit buildFailed(QStringLiteral("Could not remove stale archive: %1").arg(fi.fileName()), false);
                return;
            }
        }
    }
    if (QDir(m_extractDir).exists() && !QDir(m_extractDir).removeRecursively()) {
        emit buildFailed(QStringLiteral("Could not reset extraction directory."), false);
        return;
    }
    if (QDir(m_buildDir).exists() && !QDir(m_buildDir).removeRecursively()) {
        emit buildFailed(QStringLiteral("Could not reset build directory."), false);
        return;
    }
    if (!QDir().mkpath(m_extractDir)) {
        emit buildFailed(QStringLiteral("Could not create clean extraction directory."), false);
        return;
    }

    emit stageChanged(QStringLiteral("validating"), 0.35, QStringLiteral("Verifying downloaded archive contents…"));
    emit logLine(QStringLiteral("Archive: %1").arg(activeArchiveAbs));
    emit logLine(QStringLiteral("Clean extract dir: %1").arg(m_extractDir));
    emit logLine(QStringLiteral("Inspecting tarball entries for path safety…"));
    runStep(Step::ListArchive, QStringLiteral("tar"), {QStringLiteral("-tzf"), m_archivePath});
}

void UpdateWorker::runStep(Step step, const QString &program, const QStringList &args)
{
    m_step = step;
    m_stdoutBuffer.clear();
    m_stdoutLineBuf.clear();
    m_stderrLineBuf.clear();
    m_lastErrorLine.clear();
    m_errorSummaryLines.clear();

    if (m_process) {
        m_process->disconnect(this);
        m_process->deleteLater();
        m_process = nullptr;
    }

    m_process = new QProcess(this);
    m_process->setProcessChannelMode(QProcess::SeparateChannels);

    connect(m_process, &QProcess::readyReadStandardOutput, this, [this]() {
        if (!m_process) return;
        const QByteArray data = m_process->readAllStandardOutput();
        if (m_step == Step::ListArchive) {
            // Cap listing memory to 4 MB safety ceiling
            if (m_stdoutBuffer.size() < 4 * 1024 * 1024) {
                m_stdoutBuffer.append(data);
            }
            return;
        }
        processOutputChunk(data, false, false);
    });

    connect(m_process, &QProcess::readyReadStandardError, this, [this]() {
        if (!m_process) return;
        processOutputChunk(m_process->readAllStandardError(), true, false);
    });

    connect(m_process, &QProcess::errorOccurred, this, [this](QProcess::ProcessError err) {
        if (err == QProcess::FailedToStart) {
            finishFailure(QStringLiteral("Failed to launch required tool during update."), m_cancelled);
        }
    });

    connect(m_process, QOverload<int, QProcess::ExitStatus>::of(&QProcess::finished),
            this, [this](int exitCode, QProcess::ExitStatus exitStatus) {
        const Step finishedStep = m_step;
        if (m_process) {
            if (finishedStep == Step::ListArchive) {
                const QByteArray tail = m_process->readAllStandardOutput();
                if (!tail.isEmpty() && m_stdoutBuffer.size() < 4 * 1024 * 1024) {
                    m_stdoutBuffer.append(tail);
                }
            } else {
                processOutputChunk(m_process->readAllStandardOutput(), false, true);
            }
            processOutputChunk(m_process->readAllStandardError(), true, true);
            m_process->deleteLater();
            m_process = nullptr;
        }

        if (m_cancelled) {
            finishFailure(QStringLiteral("Update cancelled by user."), true);
            return;
        }

        if (exitStatus != QProcess::NormalExit || exitCode != 0) {
            QString detail;
            if (!m_errorSummaryLines.isEmpty()) {
                detail = m_errorSummaryLines.join(QStringLiteral(" | "));
            } else if (!m_lastErrorLine.isEmpty()) {
                detail = m_lastErrorLine;
            } else {
                detail = QStringLiteral("Process exited with code %1.").arg(exitCode);
            }
            switch (finishedStep) {
            case Step::ListArchive:
                finishFailure(QStringLiteral("Archive integrity check failed: %1").arg(detail));
                return;
            case Step::ExtractArchive:
                finishFailure(QStringLiteral("Failed to extract archive: %1").arg(detail));
                return;
            case Step::ConfigureCmake:
                finishFailure(QStringLiteral("CMake configure failed: %1").arg(detail));
                return;
            case Step::BuildNinja:
                finishFailure(QStringLiteral("ARM64 compilation failed: %1").arg(detail));
                return;
            case Step::RunTests:
                finishFailure(QStringLiteral("Validation tests failed: %1").arg(detail));
                return;
            case Step::RunQmlLint:
                finishFailure(QStringLiteral("QML validation failed: %1").arg(detail));
                return;
            case Step::Idle:
                return;
            }
        }

        switch (finishedStep) {
        case Step::ListArchive: {
            QString err;
            if (!verifyArchiveEntries(m_stdoutBuffer, err)) {
                finishFailure(err);
                return;
            }
            emit stageChanged(QStringLiteral("validating"), 0.40, QStringLiteral("Extracting verified source archive…"));
            emit logLine(QStringLiteral("Archive entries validated; extracting safely…"));
            runStep(Step::ExtractArchive, QStringLiteral("tar"),
                    {QStringLiteral("-xzf"), m_archivePath, QStringLiteral("-C"), m_extractDir, QStringLiteral("--no-same-owner")});
            return;
        }

        case Step::ExtractArchive: {
            m_sourceDir = locateKraneSourceDir(m_extractDir);
            QString err;
            if (!verifyRepositoryContents(m_sourceDir, err)) {
                finishFailure(err);
                return;
            }
            emit stageChanged(QStringLiteral("building"), 0.46, QStringLiteral("Configuring ARM64 Release build…"));
            emit logLine(QStringLiteral("Verified Krane Next project at %1").arg(m_sourceDir));
            runStep(Step::ConfigureCmake, QStringLiteral("cmake"), {
                QStringLiteral("-S"), m_sourceDir,
                QStringLiteral("-B"), m_buildDir,
                QStringLiteral("-G"), QStringLiteral("Ninja"),
                QStringLiteral("-DCMAKE_BUILD_TYPE=Release"),
                QStringLiteral("-DCMAKE_INSTALL_PREFIX=/usr"),
                QStringLiteral("-DKRANE_BUILD_TESTS=ON")
            });
            return;
        }

        case Step::ConfigureCmake:
            emit stageChanged(QStringLiteral("building"), 0.52, QStringLiteral("Compiling with single job (-j1) for MT8183…"));
            emit logLine(QStringLiteral("Starting cmake --build -j1 (low-RAM mode)…"));
            runStep(Step::BuildNinja, QStringLiteral("cmake"), {
                QStringLiteral("--build"), m_buildDir,
                QStringLiteral("-j1")
            });
            return;

        case Step::BuildNinja: {
            QString err;
            if (!verifyBuiltBinary(m_buildDir, err)) {
                finishFailure(err);
                return;
            }
            emit stageChanged(QStringLiteral("validating"), 0.82, QStringLiteral("Running unit & validation tests…"));
            emit logLine(QStringLiteral("Build completed; running ctest…"));
            runStep(Step::RunTests, QStringLiteral("ctest"), {
                QStringLiteral("--test-dir"), m_buildDir,
                QStringLiteral("--output-on-failure")
            });
            return;
        }

        case Step::RunTests: {
            const QString qmlLint = findQmlLintBinary();
            if (!qmlLint.isEmpty()) {
                QStringList qmlArgs;
                const QString mainQml = QDir(m_sourceDir).filePath(QStringLiteral("qml/Main.qml"));
                if (QFileInfo::exists(mainQml)) qmlArgs.append(mainQml);
                const QDir qmlRoot(QDir(m_sourceDir).filePath(QStringLiteral("qml")));
                for (const QString &sub : {QStringLiteral("components"), QStringLiteral("windows"), QStringLiteral("widgets"), QStringLiteral("theme")}) {
                    const QDir subDir(qmlRoot.filePath(sub));
                    const QFileInfoList files = subDir.entryInfoList({QStringLiteral("*.qml")}, QDir::Files);
                    for (const QFileInfo &fi : files) {
                        qmlArgs.append(fi.absoluteFilePath());
                    }
                }
                if (!qmlArgs.isEmpty()) {
                    emit stageChanged(QStringLiteral("validating"), 0.87, QStringLiteral("Running QML validation checks…"));
                    emit logLine(QStringLiteral("Validating %1 QML files with qmllint…").arg(qmlArgs.size()));
                    runStep(Step::RunQmlLint, qmlLint, qmlArgs);
                    return;
                }
            } else {
                emit logLine(QStringLiteral("qmllint not installed; skipping optional QML lint step."));
            }
            m_step = Step::Idle;
            emit stageChanged(QStringLiteral("validating"), 0.90, QStringLiteral("Build and validation passed; ready to install."));
            emit buildSucceeded(m_buildDir, m_sourceDir);
            return;
        }

        case Step::RunQmlLint:
            m_step = Step::Idle;
            emit stageChanged(QStringLiteral("validating"), 0.90, QStringLiteral("Build, tests, and QML validation passed."));
            emit buildSucceeded(m_buildDir, m_sourceDir);
            return;

        case Step::Idle:
            return;
        }
    });

    m_process->start(program, args);
}

bool UpdateWorker::isErrorDiagnosticLine(const QString &line)
{
    return line.contains(QStringLiteral("error:"), Qt::CaseInsensitive)
        || line.contains(QStringLiteral("fatal error"), Qt::CaseInsensitive)
        || line.contains(QStringLiteral("CMake Error"), Qt::CaseInsensitive)
        || line.contains(QStringLiteral("FAILED:"), Qt::CaseSensitive)
        || line.contains(QStringLiteral("undefined reference"), Qt::CaseInsensitive)
        || line.contains(QStringLiteral("collect2:"), Qt::CaseInsensitive)
        || line.contains(QStringLiteral("No such file or directory"), Qt::CaseInsensitive)
        || line.contains(QStringLiteral("Could not find"), Qt::CaseInsensitive)
        || line.contains(QStringLiteral("ninja: error:"), Qt::CaseInsensitive)
        || line.contains(QStringLiteral("ninja: build stopped"), Qt::CaseInsensitive);
}

void UpdateWorker::processOutputChunk(const QByteArray &data, bool isStderr, bool flush)
{
    QByteArray &buf = isStderr ? m_stderrLineBuf : m_stdoutLineBuf;
    buf.append(data);

    int nlPos = -1;
    while ((nlPos = buf.indexOf('\n')) >= 0) {
        const QByteArray raw = buf.left(nlPos);
        buf.remove(0, nlPos + 1);
        const QString line = QString::fromUtf8(raw).trimmed();
        if (line.isEmpty()) continue;

        if (!isStderr && m_step == Step::BuildNinja) {
            parseBuildProgress(line);
        }
        if (isStderr) {
            m_lastErrorLine = line.left(260);
        }
        if (isErrorDiagnosticLine(line)) {
            const QString clipped = line.left(260);
            if (!m_errorSummaryLines.contains(clipped)) {
                if (m_errorSummaryLines.size() < 3) {
                    m_errorSummaryLines.append(clipped);
                } else {
                    m_errorSummaryLines.last() = clipped;
                }
            }
            m_lastErrorLine = clipped;
        }
        emit logLine(line.left(320));
    }

    if (flush && !buf.isEmpty()) {
        const QString line = QString::fromUtf8(buf).trimmed();
        buf.clear();
        if (!line.isEmpty()) {
            if (!isStderr && m_step == Step::BuildNinja) {
                parseBuildProgress(line);
            }
            if (isStderr) {
                m_lastErrorLine = line.left(260);
            }
            if (isErrorDiagnosticLine(line)) {
                const QString clipped = line.left(260);
                if (!m_errorSummaryLines.contains(clipped) && m_errorSummaryLines.size() < 3) {
                    m_errorSummaryLines.append(clipped);
                }
                m_lastErrorLine = clipped;
            }
            emit logLine(line.left(320));
        }
    }
}

void UpdateWorker::finishFailure(const QString &message, bool cancelled)
{
    m_step = Step::Idle;
    if (m_process) {
        m_process->disconnect(this);
        if (m_process->state() != QProcess::NotRunning) {
            m_process->kill();
        }
        m_process->deleteLater();
        m_process = nullptr;
    }
    if (!m_archivePath.isEmpty() && QFileInfo::exists(m_archivePath)) {
        QFile::remove(m_archivePath);
    }
    emit buildFailed(message, cancelled);
}

bool UpdateWorker::verifyArchiveEntries(const QByteArray &tarListOutput, QString &errorOut) const
{
    const QString text = QString::fromUtf8(tarListOutput);
    const QStringList lines = text.split(QLatin1Char('\n'), Qt::SkipEmptyParts);
    if (lines.isEmpty()) {
        errorOut = QStringLiteral("Archive is empty.");
        return false;
    }
    if (lines.size() > 15000) {
        errorOut = QStringLiteral("Archive contains too many entries.");
        return false;
    }
    for (const QString &line : lines) {
        if (!utils::isSafeTarEntryPath(line.toStdString())) {
            errorOut = QStringLiteral("Unsafe path detected in archive: %1").arg(line.left(120));
            return false;
        }
    }
    return true;
}

QString UpdateWorker::locateKraneSourceDir(const QString &extractDir) const
{
    QDir base(extractDir);
    const QFileInfoList topDirs = base.entryInfoList(QDir::Dirs | QDir::NoDotAndDotDot);
    for (const QFileInfo &fi : topDirs) {
        const QString nested = QDir(fi.absoluteFilePath()).filePath(QStringLiteral("krane-next"));
        if (QFileInfo::exists(QDir(nested).filePath(QStringLiteral("CMakeLists.txt")))) {
            return nested;
        }
        if (QFileInfo::exists(QDir(fi.absoluteFilePath()).filePath(QStringLiteral("CMakeLists.txt")))) {
            return fi.absoluteFilePath();
        }
    }
    if (QFileInfo::exists(base.filePath(QStringLiteral("CMakeLists.txt")))) {
        return extractDir;
    }
    return QString();
}

bool UpdateWorker::verifyRepositoryContents(const QString &srcDir, QString &errorOut) const
{
    if (srcDir.isEmpty()) {
        errorOut = QStringLiteral("Downloaded archive does not contain a Krane Next CMakeLists.txt.");
        return false;
    }

    QFile cmakeFile(QDir(srcDir).filePath(QStringLiteral("CMakeLists.txt")));
    if (!cmakeFile.open(QIODevice::ReadOnly | QIODevice::Text)) {
        errorOut = QStringLiteral("Could not read CMakeLists.txt in downloaded source.");
        return false;
    }
    const QString cmakeText = QString::fromUtf8(cmakeFile.read(64 * 1024));
    cmakeFile.close();

    if (!cmakeText.contains(QStringLiteral("project(krane-next"))) {
        errorOut = QStringLiteral("Repository verification failed: unexpected CMake project name.");
        return false;
    }

    if (!QFileInfo::exists(QDir(srcDir).filePath(QStringLiteral("src/main.cpp")))
        || !QFileInfo::exists(QDir(srcDir).filePath(QStringLiteral("qml/Main.qml")))) {
        errorOut = QStringLiteral("Repository verification failed: missing core Krane Next source files.");
        return false;
    }

    QFile x11WmFile(QDir(srcDir).filePath(QStringLiteral("src/core/X11WindowManager.cpp")));
    if (x11WmFile.open(QIODevice::ReadOnly | QIODevice::Text)) {
        const QByteArray x11Src = x11WmFile.read(256 * 1024);
        x11WmFile.close();
        if (utils::containsBrokenQt612NativeInterfaceCall(x11Src.toStdString())) {
            errorOut = QStringLiteral(
                "Downloaded GitHub commit still contains the broken Qt 6.12 call "
                "QGuiApplication::nativeInterface in src/core/X11WindowManager.cpp. "
                "Push the fixed source to GitHub main and check for updates again."
            );
            return false;
        }
    }

    return true;
}

bool UpdateWorker::verifyBuiltBinary(const QString &buildDir, QString &errorOut) const
{
    const QString binPath = QDir(buildDir).filePath(QStringLiteral("krane-next"));
    QFileInfo info(binPath);
    if (!info.exists() || !info.isExecutable() || info.size() < 64 * 1024) {
        errorOut = QStringLiteral("Built krane-next binary is missing or invalid.");
        return false;
    }
    if (!isElfBinary(binPath)) {
        errorOut = QStringLiteral("Built krane-next output is not a valid ELF executable.");
        return false;
    }
    return true;
}

void UpdateWorker::parseBuildProgress(const QString &line)
{
    // Ninja prints lines like "[14/42] Building CXX object ..."
    static const QRegularExpression ninjaRe(QStringLiteral("^\\[(\\d+)/(\\d+)\\]\\s*(.+)$"));
    const auto match = ninjaRe.match(line);
    if (!match.hasMatch()) return;

    const int done = match.captured(1).toInt();
    const int total = match.captured(2).toInt();
    if (total <= 0) return;

    const double frac = qBound(0.0, static_cast<double>(done) / static_cast<double>(total), 1.0);
    const double overall = 0.52 + frac * 0.28; // Map build into 52%..80%
    emit stageChanged(QStringLiteral("building"), overall,
                      QStringLiteral("Building %1/%2 (single-job -j1)").arg(done).arg(total));
}

} // namespace krane
