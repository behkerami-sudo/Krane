#include "FileManagerService.h"

#include <QDateTime>
#include <QDesktopServices>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QMimeDatabase>
#include <QProcess>
#include <QStandardPaths>
#include <QStorageInfo>
#include <QUrl>
#include <QVariantMap>

namespace krane {

namespace {

constexpr int kMaxDirectoryEntries = 1500;

QString humanReadableGiB(qint64 bytes)
{
    const double gib = static_cast<double>(bytes) / (1024.0 * 1024.0 * 1024.0);
    if (gib >= 10.0) {
        return QString::number(gib, 'f', 0) + QStringLiteral(" GB");
    }
    return QString::number(gib, 'f', 1) + QStringLiteral(" GB");
}

} // namespace

FileManagerService::FileManagerService(QObject *parent)
    : QObject(parent)
{
    rebuildPlaces();
    const QString home = QDir::homePath();
    setCurrentPathInternal(home.isEmpty() ? QStringLiteral("/") : home, true);
}

bool FileManagerService::canGoUp() const
{
    if (m_currentPath.isEmpty() || m_currentPath == QStringLiteral("/")) {
        return false;
    }
    QDir d(m_currentPath);
    return d.cdUp();
}

void FileManagerService::setShowHidden(bool show)
{
    if (m_showHidden == show) return;
    m_showHidden = show;
    emit showHiddenChanged();
    reloadDirectory();
}

void FileManagerService::setViewMode(const QString &mode)
{
    const QString normalized = (mode == QStringLiteral("list")) ? QStringLiteral("list") : QStringLiteral("grid");
    if (m_viewMode == normalized) return;
    m_viewMode = normalized;
    emit viewModeChanged();
}

void FileManagerService::setFilterText(const QString &text)
{
    if (m_filterText == text) return;
    m_filterText = text;
    emit filterTextChanged();
    reloadDirectory();
}

void FileManagerService::navigateTo(const QString &path)
{
    const QString trimmed = path.trimmed();
    if (trimmed.isEmpty()) return;

    QFileInfo info(trimmed);
    if (!info.exists()) {
        setError(QStringLiteral("Folder does not exist: %1").arg(trimmed));
        return;
    }
    if (!info.isDir()) {
        openEntry(info.absoluteFilePath());
        return;
    }

    const QString canonical = QDir::cleanPath(info.absoluteFilePath());
    if (canonical != m_currentPath) {
        m_filterText.clear();
        emit filterTextChanged();
    }
    setCurrentPathInternal(canonical, true);
}

void FileManagerService::goBack()
{
    if (!canGoBack()) return;
    --m_historyIndex;
    emit historyChanged();
    setCurrentPathInternal(m_history.at(m_historyIndex), false);
}

void FileManagerService::goForward()
{
    if (!canGoForward()) return;
    ++m_historyIndex;
    emit historyChanged();
    setCurrentPathInternal(m_history.at(m_historyIndex), false);
}

void FileManagerService::goUp()
{
    QDir d(m_currentPath);
    if (!d.cdUp()) return;
    navigateTo(d.absolutePath());
}

void FileManagerService::refresh()
{
    rebuildPlaces();
    reloadDirectory();
}

void FileManagerService::openEntry(const QString &path)
{
    QFileInfo info(path);
    if (!info.exists()) {
        setError(QStringLiteral("Item not found: %1").arg(path));
        return;
    }
    if (info.isDir()) {
        navigateTo(info.absoluteFilePath());
        return;
    }

    const QString absPath = info.absoluteFilePath();
    if (!QDesktopServices::openUrl(QUrl::fromLocalFile(absPath))) {
        if (!QProcess::startDetached(QStringLiteral("xdg-open"), {absPath})) {
            setError(QStringLiteral("Could not open file: %1").arg(info.fileName()));
            return;
        }
    }
    setStatus(QStringLiteral("Opened %1").arg(info.fileName()));
}

bool FileManagerService::isValidEntryName(const QString &name)
{
    const QString trimmed = name.trimmed();
    if (trimmed.isEmpty() || trimmed == QStringLiteral(".") || trimmed == QStringLiteral("..")) {
        return false;
    }
    if (trimmed.contains(QLatin1Char('/')) || trimmed.contains(QLatin1Char('\0'))) {
        return false;
    }
    return true;
}

bool FileManagerService::createFolder(const QString &name)
{
    const QString trimmed = name.trimmed();
    if (!isValidEntryName(trimmed)) {
        setError(QStringLiteral("Enter a valid folder name (no slashes)."));
        return false;
    }

    QDir dir(m_currentPath);
    if (dir.exists(trimmed)) {
        setError(QStringLiteral("An item named \"%1\" already exists.").arg(trimmed));
        return false;
    }
    if (!dir.mkdir(trimmed)) {
        setError(QStringLiteral("Could not create folder \"%1\".").arg(trimmed));
        return false;
    }
    setStatus(QStringLiteral("Created folder %1").arg(trimmed));
    reloadDirectory();
    return true;
}

bool FileManagerService::renameEntry(const QString &path, const QString &newName)
{
    const QString trimmed = newName.trimmed();
    if (!isValidEntryName(trimmed)) {
        setError(QStringLiteral("Enter a valid name (no slashes)."));
        return false;
    }

    QFileInfo srcInfo(path);
    if (!srcInfo.exists()) {
        setError(QStringLiteral("Item no longer exists."));
        return false;
    }

    const QString dstPath = QDir(srcInfo.absolutePath()).filePath(trimmed);
    if (QFileInfo::exists(dstPath)) {
        setError(QStringLiteral("An item named \"%1\" already exists.").arg(trimmed));
        return false;
    }

    if (!QFile::rename(srcInfo.absoluteFilePath(), dstPath)) {
        setError(QStringLiteral("Could not rename \"%1\".").arg(srcInfo.fileName()));
        return false;
    }

    if (m_clipboardPath == srcInfo.absoluteFilePath()) {
        m_clipboardPath = dstPath;
        emit clipboardChanged();
    }
    setStatus(QStringLiteral("Renamed to %1").arg(trimmed));
    reloadDirectory();
    return true;
}

bool FileManagerService::deleteEntry(const QString &path)
{
    QFileInfo info(path);
    if (!info.exists()) {
        setError(QStringLiteral("Item no longer exists."));
        return false;
    }

    const QString absPath = QDir::cleanPath(info.absoluteFilePath());
    if (absPath == QStringLiteral("/") || absPath == QDir::homePath()) {
        setError(QStringLiteral("Protected directory cannot be deleted."));
        return false;
    }

    // Prefer moving to trash via Qt 6 when supported; otherwise delete directly after UI confirm.
    bool removed = false;
    QString trashedPath;
    if (QFile::moveToTrash(absPath, &trashedPath)) {
        removed = true;
        setStatus(QStringLiteral("Moved %1 to Trash").arg(info.fileName()));
    } else if (info.isDir()) {
        QDir d(absPath);
        removed = d.removeRecursively();
        if (removed) setStatus(QStringLiteral("Deleted folder %1").arg(info.fileName()));
    } else {
        removed = QFile::remove(absPath);
        if (removed) setStatus(QStringLiteral("Deleted %1").arg(info.fileName()));
    }

    if (!removed) {
        setError(QStringLiteral("Permission denied deleting \"%1\".").arg(info.fileName()));
        return false;
    }

    if (m_clipboardPath == absPath) {
        m_clipboardPath.clear();
        m_clipboardIsCut = false;
        emit clipboardChanged();
    }
    reloadDirectory();
    return true;
}

void FileManagerService::copyEntry(const QString &path)
{
    QFileInfo info(path);
    if (!info.exists()) {
        setError(QStringLiteral("Item not found."));
        return;
    }
    m_clipboardPath = info.absoluteFilePath();
    m_clipboardIsCut = false;
    emit clipboardChanged();
    setStatus(QStringLiteral("Copied %1").arg(info.fileName()));
}

void FileManagerService::cutEntry(const QString &path)
{
    QFileInfo info(path);
    if (!info.exists()) {
        setError(QStringLiteral("Item not found."));
        return;
    }
    m_clipboardPath = info.absoluteFilePath();
    m_clipboardIsCut = true;
    emit clipboardChanged();
    setStatus(QStringLiteral("Ready to move %1").arg(info.fileName()));
}

bool FileManagerService::copyDirectoryRecursive(const QString &srcPath, const QString &dstPath)
{
    QDir srcDir(srcPath);
    if (!srcDir.exists()) return false;

    QDir dstDir;
    if (!dstDir.mkpath(dstPath)) return false;

    const QFileInfoList items = srcDir.entryInfoList(QDir::NoDotAndDotDot | QDir::AllEntries | QDir::Hidden | QDir::System);
    for (const QFileInfo &item : items) {
        const QString nextSrc = item.absoluteFilePath();
        const QString nextDst = QDir(dstPath).filePath(item.fileName());
        if (item.isSymLink()) {
            QFile::link(item.symLinkTarget(), nextDst);
        } else if (item.isDir()) {
            if (!copyDirectoryRecursive(nextSrc, nextDst)) return false;
        } else {
            if (!QFile::copy(nextSrc, nextDst)) return false;
        }
    }
    return true;
}

bool FileManagerService::pasteHere()
{
    if (m_clipboardPath.isEmpty()) {
        setError(QStringLiteral("Clipboard is empty."));
        return false;
    }

    QFileInfo srcInfo(m_clipboardPath);
    if (!srcInfo.exists()) {
        setError(QStringLiteral("Source item no longer exists."));
        m_clipboardPath.clear();
        m_clipboardIsCut = false;
        emit clipboardChanged();
        return false;
    }

    const QString baseName = srcInfo.fileName();
    QDir targetDir(m_currentPath);
    QString dstPath = targetDir.filePath(baseName);

    // Prevent copying/moving a directory inside itself
    if (srcInfo.isDir()) {
        const QString cleanSrc = QDir::cleanPath(srcInfo.absoluteFilePath());
        const QString cleanDst = QDir::cleanPath(m_currentPath);
        if (cleanDst == cleanSrc || cleanDst.startsWith(cleanSrc + QLatin1Char('/'))) {
            setError(QStringLiteral("Cannot paste a folder inside itself."));
            return false;
        }
    }

    // Generate non-colliding copy name when pasting in the same folder
    if (QFileInfo::exists(dstPath)) {
        if (m_clipboardIsCut && QDir::cleanPath(dstPath) == QDir::cleanPath(srcInfo.absoluteFilePath())) {
            m_clipboardPath.clear();
            m_clipboardIsCut = false;
            emit clipboardChanged();
            setStatus(QStringLiteral("Item is already here"));
            return true;
        }
        const QString stem = srcInfo.isDir() ? baseName : srcInfo.completeBaseName();
        const QString ext = (!srcInfo.isDir() && !srcInfo.suffix().isEmpty())
            ? (QLatin1Char('.') + srcInfo.suffix())
            : QString();
        int idx = 1;
        do {
            const QString candidate = (idx == 1)
                ? QStringLiteral("%1 (copy)%2").arg(stem, ext)
                : QStringLiteral("%1 (copy %2)%3").arg(stem, QString::number(idx), ext);
            dstPath = targetDir.filePath(candidate);
            ++idx;
        } while (QFileInfo::exists(dstPath) && idx < 100);
    }

    bool ok = false;
    if (m_clipboardIsCut) {
        ok = QFile::rename(srcInfo.absoluteFilePath(), dstPath);
        if (!ok) {
            if (srcInfo.isDir()) {
                ok = copyDirectoryRecursive(srcInfo.absoluteFilePath(), dstPath)
                    && QDir(srcInfo.absoluteFilePath()).removeRecursively();
            } else {
                ok = QFile::copy(srcInfo.absoluteFilePath(), dstPath) && QFile::remove(srcInfo.absoluteFilePath());
            }
        }
        if (ok) {
            m_clipboardPath.clear();
            m_clipboardIsCut = false;
            emit clipboardChanged();
            setStatus(QStringLiteral("Moved %1").arg(baseName));
        }
    } else {
        if (srcInfo.isDir()) {
            ok = copyDirectoryRecursive(srcInfo.absoluteFilePath(), dstPath);
        } else {
            ok = QFile::copy(srcInfo.absoluteFilePath(), dstPath);
        }
        if (ok) {
            setStatus(QStringLiteral("Copied %1").arg(baseName));
        }
    }

    if (!ok) {
        setError(QStringLiteral("Paste failed for \"%1\".").arg(baseName));
        return false;
    }

    reloadDirectory();
    return true;
}

void FileManagerService::openInPcmanfm(const QString &path)
{
    const QString target = path.trimmed().isEmpty() ? m_currentPath : path.trimmed();
    if (!QProcess::startDetached(QStringLiteral("pcmanfm-qt"), {target})) {
        if (!QDesktopServices::openUrl(QUrl::fromLocalFile(target))) {
            setError(QStringLiteral("pcmanfm-qt is not installed."));
            return;
        }
    }
    setStatus(QStringLiteral("Opened in PCManFM-Qt"));
}

void FileManagerService::clearError()
{
    if (m_lastError.isEmpty()) return;
    m_lastError.clear();
    emit statusChanged();
}

void FileManagerService::setCurrentPathInternal(const QString &path, bool recordHistory)
{
    const QString clean = QDir::cleanPath(path);
    if (recordHistory) {
        while (m_history.size() > m_historyIndex + 1) {
            m_history.removeLast();
        }
        if (m_history.isEmpty() || m_history.last() != clean) {
            m_history.append(clean);
            m_historyIndex = m_history.size() - 1;
            emit historyChanged();
        }
    }

    if (m_currentPath != clean) {
        m_currentPath = clean;
        rebuildBreadcrumbs();
        emit currentPathChanged();
    } else {
        rebuildBreadcrumbs();
    }

    reloadDirectory();
}

void FileManagerService::rebuildPlaces()
{
    QVariantList list;
    auto addPlace = [&list](const QString &label, const QString &path, const QString &icon,
                            const QString &group, double usedFraction = -1.0, const QString &detail = QString()) {
        if (path.isEmpty() || !QDir(path).exists()) return;
        QVariantMap m;
        m.insert(QStringLiteral("label"), label);
        m.insert(QStringLiteral("path"), QDir::cleanPath(path));
        m.insert(QStringLiteral("icon"), icon);
        m.insert(QStringLiteral("group"), group);
        m.insert(QStringLiteral("usedFraction"), usedFraction);
        m.insert(QStringLiteral("detail"), detail);
        list.append(m);
    };

    const QString home = QDir::homePath();
    addPlace(QStringLiteral("Home"), home, QStringLiteral("user-home"), QStringLiteral("places"));
    addPlace(QStringLiteral("Desktop"), QStandardPaths::writableLocation(QStandardPaths::DesktopLocation), QStringLiteral("user-desktop"), QStringLiteral("places"));
    addPlace(QStringLiteral("Documents"), QStandardPaths::writableLocation(QStandardPaths::DocumentsLocation), QStringLiteral("folder-documents"), QStringLiteral("places"));
    addPlace(QStringLiteral("Downloads"), QStandardPaths::writableLocation(QStandardPaths::DownloadLocation), QStringLiteral("folder-download"), QStringLiteral("places"));
    addPlace(QStringLiteral("Pictures"), QStandardPaths::writableLocation(QStandardPaths::PicturesLocation), QStringLiteral("folder-pictures"), QStringLiteral("places"));
    addPlace(QStringLiteral("Music"), QStandardPaths::writableLocation(QStandardPaths::MusicLocation), QStringLiteral("folder-music"), QStringLiteral("places"));
    addPlace(QStringLiteral("Videos"), QStandardPaths::writableLocation(QStandardPaths::MoviesLocation), QStringLiteral("folder-videos"), QStringLiteral("places"));

    // Mounted storage volumes via QStorageInfo (root + removable media)
    QStringList seenRoots;
    for (const QStorageInfo &vol : QStorageInfo::mountedVolumes()) {
        if (!vol.isValid() || !vol.isReady() || vol.bytesTotal() <= 0) continue;
        const QString root = QDir::cleanPath(vol.rootPath());
        if (seenRoots.contains(root)) continue;

        const bool isRoot = (root == QStringLiteral("/"));
        const bool isRemovable = root.startsWith(QStringLiteral("/run/media/"))
            || root.startsWith(QStringLiteral("/media/"))
            || root.startsWith(QStringLiteral("/mnt/"));
        if (!isRoot && !isRemovable) continue;

        seenRoots.append(root);
        const qint64 total = vol.bytesTotal();
        const qint64 avail = vol.bytesAvailable();
        const double used = qBound(0.0, static_cast<double>(total - avail) / static_cast<double>(total), 1.0);
        const QString label = isRoot
            ? QStringLiteral("System")
            : (vol.displayName().isEmpty() ? QFileInfo(root).fileName() : vol.displayName());
        const QString detail = QStringLiteral("%1 free").arg(humanReadableGiB(avail));
        addPlace(label, root, isRoot ? QStringLiteral("drive-harddisk") : QStringLiteral("drive-removable-media"),
                 QStringLiteral("storage"), used, detail);
    }

    m_places = list;
    emit placesChanged();
}

void FileManagerService::rebuildBreadcrumbs()
{
    QVariantList crumbs;
    QVariantMap rootCrumb;
    rootCrumb.insert(QStringLiteral("label"), QStringLiteral("/"));
    rootCrumb.insert(QStringLiteral("path"), QStringLiteral("/"));
    crumbs.append(rootCrumb);

    const QString home = QDir::homePath();
    QString working = QDir::cleanPath(m_currentPath);
    QString prefix;

    if (!home.isEmpty() && (working == home || working.startsWith(home + QLatin1Char('/')))) {
        crumbs.clear();
        QVariantMap homeCrumb;
        homeCrumb.insert(QStringLiteral("label"), QStringLiteral("Home"));
        homeCrumb.insert(QStringLiteral("path"), home);
        crumbs.append(homeCrumb);
        prefix = home;
        working = working.mid(home.size());
    }

    const QStringList parts = working.split(QLatin1Char('/'), Qt::SkipEmptyParts);
    for (const QString &part : parts) {
        prefix = prefix.isEmpty() ? (QStringLiteral("/") + part) : (prefix + QLatin1Char('/') + part);
        QVariantMap c;
        c.insert(QStringLiteral("label"), part);
        c.insert(QStringLiteral("path"), prefix);
        crumbs.append(c);
    }

    m_breadcrumbs = crumbs;
}

void FileManagerService::reloadDirectory()
{
    QDir dir(m_currentPath);
    if (!dir.exists() || !dir.isReadable()) {
        m_entries.clear();
        emit entriesChanged();
        setError(QStringLiteral("Cannot read folder: %1").arg(m_currentPath));
        return;
    }

    QDir::Filters filters = QDir::NoDotAndDotDot | QDir::AllEntries | QDir::Readable;
    if (m_showHidden) {
        filters |= QDir::Hidden;
    }

    const QFileInfoList infoList = dir.entryInfoList(filters, QDir::DirsFirst | QDir::IgnoreCase | QDir::Name);
    const QString query = m_filterText.trimmed().toLower();
    QMimeDatabase mimeDb;

    QVariantList out;
    out.reserve(qMin(infoList.size(), kMaxDirectoryEntries));

    int count = 0;
    for (const QFileInfo &info : infoList) {
        if (count >= kMaxDirectoryEntries) break;

        const QString name = info.fileName();
        if (!query.isEmpty() && !name.toLower().contains(query)) {
            continue;
        }

        const bool isDir = info.isDir();
        const QString suffix = isDir ? QString() : info.suffix().toLower();
        const bool isImg = !isDir && isImageSuffix(suffix);

        QVariantMap item;
        item.insert(QStringLiteral("name"), name);
        item.insert(QStringLiteral("path"), info.absoluteFilePath());
        item.insert(QStringLiteral("isDir"), isDir);
        item.insert(QStringLiteral("sizeText"), isDir ? QStringLiteral("Folder") : formatSize(info.size()));
        item.insert(QStringLiteral("sizeBytes"), isDir ? 0LL : info.size());
        item.insert(QStringLiteral("modifiedText"), info.lastModified().toString(QStringLiteral("MMM d, hh:mm")));
        item.insert(QStringLiteral("iconName"), iconForFile(isDir, suffix));
        item.insert(QStringLiteral("isImage"), isImg);
        item.insert(QStringLiteral("mimeType"), isDir ? QStringLiteral("inode/directory") : mimeDb.mimeTypeForFile(info, QMimeDatabase::MatchExtension).name());
        out.append(item);
        ++count;
    }

    m_entries = out;
    emit entriesChanged();
}

void FileManagerService::setError(const QString &message)
{
    m_lastError = message;
    m_statusText.clear();
    emit statusChanged();
}

void FileManagerService::setStatus(const QString &message)
{
    m_lastError.clear();
    m_statusText = message;
    emit statusChanged();
}

QString FileManagerService::formatSize(qint64 bytes)
{
    if (bytes < 1024) return QString::number(bytes) + QStringLiteral(" B");
    const double kb = static_cast<double>(bytes) / 1024.0;
    if (kb < 1024.0) return QString::number(kb, 'f', kb < 10.0 ? 1 : 0) + QStringLiteral(" KB");
    const double mb = kb / 1024.0;
    if (mb < 1024.0) return QString::number(mb, 'f', mb < 10.0 ? 1 : 0) + QStringLiteral(" MB");
    const double gb = mb / 1024.0;
    return QString::number(gb, 'f', 2) + QStringLiteral(" GB");
}

QString FileManagerService::iconForFile(bool isDir, const QString &suffix)
{
    if (isDir) return QStringLiteral("folder");
    if (isImageSuffix(suffix)) return QStringLiteral("image-x-generic");
    if (suffix == QStringLiteral("pdf")) return QStringLiteral("application-pdf");
    if (suffix == QStringLiteral("mp3") || suffix == QStringLiteral("flac") || suffix == QStringLiteral("ogg")
        || suffix == QStringLiteral("wav") || suffix == QStringLiteral("m4a")) {
        return QStringLiteral("audio-x-generic");
    }
    if (suffix == QStringLiteral("mp4") || suffix == QStringLiteral("mkv") || suffix == QStringLiteral("webm")
        || suffix == QStringLiteral("avi") || suffix == QStringLiteral("mov")) {
        return QStringLiteral("video-x-generic");
    }
    if (suffix == QStringLiteral("zip") || suffix == QStringLiteral("tar") || suffix == QStringLiteral("gz")
        || suffix == QStringLiteral("xz") || suffix == QStringLiteral("7z") || suffix == QStringLiteral("zst")) {
        return QStringLiteral("package-x-generic");
    }
    if (suffix == QStringLiteral("txt") || suffix == QStringLiteral("md") || suffix == QStringLiteral("log")
        || suffix == QStringLiteral("csv") || suffix == QStringLiteral("json") || suffix == QStringLiteral("xml")
        || suffix == QStringLiteral("yaml") || suffix == QStringLiteral("yml") || suffix == QStringLiteral("ini")
        || suffix == QStringLiteral("conf")) {
        return QStringLiteral("text-x-generic");
    }
    if (suffix == QStringLiteral("sh") || suffix == QStringLiteral("py") || suffix == QStringLiteral("cpp")
        || suffix == QStringLiteral("h") || suffix == QStringLiteral("qml") || suffix == QStringLiteral("js")) {
        return QStringLiteral("text-x-script");
    }
    return QStringLiteral("text-x-generic");
}

bool FileManagerService::isImageSuffix(const QString &suffix)
{
    return suffix == QStringLiteral("png") || suffix == QStringLiteral("jpg")
        || suffix == QStringLiteral("jpeg") || suffix == QStringLiteral("webp")
        || suffix == QStringLiteral("gif") || suffix == QStringLiteral("bmp")
        || suffix == QStringLiteral("svg");
}

} // namespace krane
