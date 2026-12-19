#include "AppIndexService.h"
#include "CoreUtils.h"

#include <QClipboard>
#include <QDateTime>
#include <QDir>
#include <QDirIterator>
#include <QFile>
#include <QFileInfo>
#include <QGuiApplication>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QLocale>
#include <QProcess>
#include <QRegularExpression>
#include <QSaveFile>
#include <QSet>
#include <QStandardPaths>
#include <QTextStream>
#include <algorithm>
#include <cmath>

namespace krane {

AppIndexService::AppIndexService(QObject *parent)
    : QObject(parent)
{
    m_rescanTimer.setSingleShot(true);
    m_rescanTimer.setInterval(600);
    connect(&m_rescanTimer, &QTimer::timeout, this, &AppIndexService::rescan);
    connect(&m_watcher, &QFileSystemWatcher::directoryChanged, this, [this]() {
        m_rescanTimer.start();
    });

    loadRecentHistory();
    rescan();
}

QString AppIndexService::recentHistoryPath()
{
    return QDir::homePath() + QStringLiteral("/.config/krane-next/recent-apps.json");
}

void AppIndexService::loadRecentHistory()
{
    QFile file(recentHistoryPath());
    if (!file.open(QIODevice::ReadOnly | QIODevice::Text)) return;

    QJsonParseError err;
    const QJsonDocument doc = QJsonDocument::fromJson(file.readAll(), &err);
    if (err.error != QJsonParseError::NoError || !doc.isArray()) return;

    const QJsonArray arr = doc.array();
    for (const QJsonValue &v : arr) {
        if (!v.isObject()) continue;
        const QJsonObject obj = v.toObject();
        const QString id = obj.value(QStringLiteral("desktopId")).toString().trimmed();
        if (id.isEmpty()) continue;
        const int count = qMax(0, obj.value(QStringLiteral("launchCount")).toInt(1));
        const qint64 ts = static_cast<qint64>(obj.value(QStringLiteral("lastLaunchedMs")).toDouble(0.0));
        m_launchCounts.insert(id, count);
        if (ts > 0) m_lastLaunchedMs.insert(id, ts);
    }
}

void AppIndexService::saveRecentHistory() const
{
    QStringList ids = m_lastLaunchedMs.keys();
    std::sort(ids.begin(), ids.end(), [this](const QString &a, const QString &b) {
        return m_lastLaunchedMs.value(a) > m_lastLaunchedMs.value(b);
    });
    if (ids.size() > 24) {
        ids = ids.mid(0, 24);
    }

    QJsonArray arr;
    for (const QString &id : ids) {
        QJsonObject obj;
        obj.insert(QStringLiteral("desktopId"), id);
        obj.insert(QStringLiteral("launchCount"), m_launchCounts.value(id, 1));
        obj.insert(QStringLiteral("lastLaunchedMs"), static_cast<double>(m_lastLaunchedMs.value(id)));
        arr.append(obj);
    }

    const QString path = recentHistoryPath();
    QDir().mkpath(QFileInfo(path).absolutePath());
    QSaveFile out(path);
    if (!out.open(QIODevice::WriteOnly | QIODevice::Text)) return;
    out.write(QJsonDocument(arr).toJson(QJsonDocument::Compact));
    out.commit();
}

QString AppIndexService::formatLastLaunched(qint64 epochMs)
{
    if (epochMs <= 0) return QString();
    const qint64 nowMs = QDateTime::currentMSecsSinceEpoch();
    const qint64 deltaSec = qMax<qint64>(0, (nowMs - epochMs) / 1000);
    if (deltaSec < 60) return QStringLiteral("Just now");
    if (deltaSec < 3600) return QStringLiteral("%1m ago").arg(deltaSec / 60);
    if (deltaSec < 86400) return QStringLiteral("%1h ago").arg(deltaSec / 3600);
    return QDateTime::fromMSecsSinceEpoch(epochMs).date().toString(QStringLiteral("MMM d"));
}

void AppIndexService::rebuildRecentApps()
{
    QList<int> indices;
    for (int i = 0; i < m_records.size(); ++i) {
        if (m_records.at(i).lastLaunchedMs > 0) {
            indices.append(i);
        }
    }
    std::sort(indices.begin(), indices.end(), [this](int a, int b) {
        return m_records.at(a).lastLaunchedMs > m_records.at(b).lastLaunchedMs;
    });

    const int limit = qMin(16, indices.size());
    m_recentApps.clear();
    m_recentApps.reserve(limit);
    for (int i = 0; i < limit; ++i) {
        m_recentApps.append(toVariantMap(m_records.at(indices.at(i))));
    }
}

void AppIndexService::setupWatcher(const QStringList &dirs)
{
    const QStringList existing = m_watcher.directories();
    if (!existing.isEmpty()) {
        m_watcher.removePaths(existing);
    }
    for (const QString &dirPath : dirs) {
        if (QDir(dirPath).exists()) {
            m_watcher.addPath(dirPath);
        }
    }
}

bool AppIndexService::passesDesktopVisibility(const QString &onlyShowIn, const QString &notShowIn)
{
    const QStringList desktopTokens = {QStringLiteral("LXQt"), QStringLiteral("Openbox"), QStringLiteral("KraneNext")};
    if (!onlyShowIn.isEmpty()) {
        const QStringList allowed = onlyShowIn.split(QLatin1Char(';'), Qt::SkipEmptyParts);
        bool match = false;
        for (const QString &tok : desktopTokens) {
            if (allowed.contains(tok, Qt::CaseInsensitive)) {
                match = true;
                break;
            }
        }
        if (!match) return false;
    }
    if (!notShowIn.isEmpty()) {
        const QStringList denied = notShowIn.split(QLatin1Char(';'), Qt::SkipEmptyParts);
        for (const QString &tok : desktopTokens) {
            if (denied.contains(tok, Qt::CaseInsensitive)) {
                return false;
            }
        }
    }
    return true;
}

bool AppIndexService::passesTryExec(const QString &tryExec)
{
    if (tryExec.isEmpty()) return true;
    const QFileInfo info(tryExec);
    if (info.isAbsolute()) {
        return info.exists() && info.isExecutable();
    }
    return !QStandardPaths::findExecutable(tryExec).isEmpty();
}

void AppIndexService::rescan()
{
    m_records.clear();
    m_indexById.clear();

    QStringList searchDirs = QStandardPaths::standardLocations(QStandardPaths::ApplicationsLocation);
    const QStringList extraDirs = {
        QStringLiteral("/usr/share/applications"),
        QDir::homePath() + QStringLiteral("/.local/share/flatpak/exports/share/applications"),
        QStringLiteral("/var/lib/flatpak/exports/share/applications"),
    };
    for (const QString &d : extraDirs) {
        if (!searchDirs.contains(d)) {
            searchDirs.append(d);
        }
    }
    setupWatcher(searchDirs);

    const QString localeFull = QLocale::system().name();                  // e.g. en_US
    const QString localeLang = localeFull.section(QLatin1Char('_'), 0, 0); // e.g. en
    const QString localizedNameKey = QStringLiteral("Name[%1]").arg(localeFull);
    const QString localizedNameLangKey = QStringLiteral("Name[%1]").arg(localeLang);
    const QString localizedCommentKey = QStringLiteral("Comment[%1]").arg(localeFull);
    const QString localizedCommentLangKey = QStringLiteral("Comment[%1]").arg(localeLang);

    QSet<QString> seenIds;
    QSet<QString> categorySet;

    for (const QString &dirPath : searchDirs) {
        QDir dir(dirPath);
        if (!dir.exists()) continue;

        QDirIterator it(dirPath, {QStringLiteral("*.desktop")}, QDir::Files | QDir::Readable, QDirIterator::Subdirectories);
        while (it.hasNext()) {
            const QString filePath = it.next();
            const QString relPath = dir.relativeFilePath(filePath);
            QString desktopId = relPath;
            desktopId.replace(QLatin1Char('/'), QLatin1Char('-'));
            if (seenIds.contains(desktopId)) continue;
            seenIds.insert(desktopId);

            QFile file(filePath);
            if (!file.open(QIODevice::ReadOnly | QIODevice::Text)) continue;

            bool inDesktopEntry = false;
            bool hidden = false;
            bool noDisplay = false;
            QString type;
            QString onlyShowIn;
            QString notShowIn;
            QString locName;
            QString locComment;
            AppRecord rec;
            rec.desktopId = desktopId;
            rec.launchCount = m_launchCounts.value(desktopId, 0);
            rec.lastLaunchedMs = m_lastLaunchedMs.value(desktopId, 0);

            QTextStream in(&file);
            while (!in.atEnd()) {
                const QString line = in.readLine().trimmed();
                if (line.isEmpty() || line.startsWith(QLatin1Char('#'))) continue;
                if (line.startsWith(QLatin1Char('['))) {
                    inDesktopEntry = (line == QStringLiteral("[Desktop Entry]"));
                    continue;
                }
                if (!inDesktopEntry) continue;

                const int eq = line.indexOf(QLatin1Char('='));
                if (eq <= 0) continue;

                const QString key = line.left(eq).trimmed();
                const QString val = line.mid(eq + 1).trimmed();

                if (key == QStringLiteral("Type")) type = val;
                else if (key == QStringLiteral("Hidden")) hidden = (val == QStringLiteral("true"));
                else if (key == QStringLiteral("NoDisplay")) noDisplay = (val == QStringLiteral("true"));
                else if (key == QStringLiteral("OnlyShowIn")) onlyShowIn = val;
                else if (key == QStringLiteral("NotShowIn")) notShowIn = val;
                else if (key == QStringLiteral("Name") && rec.name.isEmpty()) rec.name = val;
                else if (key == localizedNameKey || (locName.isEmpty() && key == localizedNameLangKey)) locName = val;
                else if (key == QStringLiteral("GenericName") && rec.genericName.isEmpty()) rec.genericName = val;
                else if (key == QStringLiteral("Comment") && rec.comment.isEmpty()) rec.comment = val;
                else if (key == localizedCommentKey || (locComment.isEmpty() && key == localizedCommentLangKey)) locComment = val;
                else if (key == QStringLiteral("Exec")) rec.exec = val;
                else if (key == QStringLiteral("TryExec")) rec.tryExec = val;
                else if (key == QStringLiteral("Icon")) rec.icon = val;
                else if (key == QStringLiteral("Categories")) rec.category = normalizeCategory(val);
                else if (key == QStringLiteral("Path")) rec.workingDir = val;
                else if (key == QStringLiteral("Terminal")) rec.terminal = (val == QStringLiteral("true"));
            }

            if (!locName.isEmpty()) rec.name = locName;
            if (!locComment.isEmpty()) rec.comment = locComment;

            if (type != QStringLiteral("Application") || hidden || noDisplay ||
                rec.name.isEmpty() || rec.exec.isEmpty() ||
                !passesDesktopVisibility(onlyShowIn, notShowIn) ||
                !passesTryExec(rec.tryExec)) {
                continue;
            }
            if (rec.category.isEmpty()) {
                rec.category = QStringLiteral("Other");
            }
            categorySet.insert(rec.category);
            m_records.append(rec);
        }
    }

    std::sort(m_records.begin(), m_records.end(), [](const AppRecord &a, const AppRecord &b) {
        return a.name.compare(b.name, Qt::CaseInsensitive) < 0;
    });

    m_apps.clear();
    for (int i = 0; i < m_records.size(); ++i) {
        m_indexById.insert(m_records.at(i).desktopId, i);
        m_apps.append(toVariantMap(m_records.at(i)));
    }

    m_categories = QStringList(categorySet.cbegin(), categorySet.cend());
    m_categories.sort(Qt::CaseInsensitive);
    m_categories.prepend(QStringLiteral("All"));

    rebuildRecentApps();
    emit appsChanged();
}

QVariantList AppIndexService::filterApps(const QString &query, const QString &category) const
{
    const QString q = query.trimmed().toLower();
    const bool filterCat = !category.isEmpty() && category != QStringLiteral("All");

    struct Scored {
        int index;
        int score;
    };
    QList<Scored> matches;

    for (int i = 0; i < m_records.size(); ++i) {
        const AppRecord &rec = m_records.at(i);
        if (filterCat && rec.category.compare(category, Qt::CaseInsensitive) != 0) {
            continue;
        }
        const int s = q.isEmpty() ? (10 + rec.launchCount) : matchScore(rec, q);
        if (s > 0) {
            matches.append({i, s});
        }
    }

    std::sort(matches.begin(), matches.end(), [this](const Scored &a, const Scored &b) {
        if (a.score != b.score) return a.score > b.score;
        return m_records.at(a.index).name.compare(m_records.at(b.index).name, Qt::CaseInsensitive) < 0;
    });

    QVariantList result;
    for (const Scored &m : matches) {
        result.append(toVariantMap(m_records.at(m.index)));
    }
    return result;
}

QVariantList AppIndexService::groupedApps(const QString &query) const
{
    const QVariantList filtered = filterApps(query, QStringLiteral("All"));
    QHash<QString, QVariantList> buckets;
    QStringList order;

    for (const QVariant &item : filtered) {
        const QVariantMap map = item.toMap();
        const QString cat = map.value(QStringLiteral("category")).toString();
        if (!buckets.contains(cat)) {
            order.append(cat);
        }
        buckets[cat].append(map);
    }

    order.sort(Qt::CaseInsensitive);
    // Keep "Other" cleanly at the end of the library
    const int otherIdx = order.indexOf(QStringLiteral("Other"));
    if (otherIdx >= 0 && otherIdx != order.size() - 1) {
        order.move(otherIdx, order.size() - 1);
    }

    QVariantList groups;
    groups.reserve(order.size());
    for (const QString &cat : order) {
        QVariantList apps = buckets.value(cat);
        std::sort(apps.begin(), apps.end(), [](const QVariant &a, const QVariant &b) {
            return a.toMap().value(QStringLiteral("name")).toString()
                       .compare(b.toMap().value(QStringLiteral("name")).toString(), Qt::CaseInsensitive) < 0;
        });
        groups.append(QVariantMap{
            {QStringLiteral("category"), cat},
            {QStringLiteral("apps"), apps},
        });
    }
    return groups;
}

void AppIndexService::clearRecentApps()
{
    m_lastLaunchedMs.clear();
    for (AppRecord &rec : m_records) {
        rec.lastLaunchedMs = 0;
    }
    saveRecentHistory();
    rebuildRecentApps();
    emit appsChanged();
}

void AppIndexService::removeRecentApp(const QString &desktopId)
{
    if (!m_lastLaunchedMs.contains(desktopId)) return;
    m_lastLaunchedMs.remove(desktopId);
    if (m_indexById.contains(desktopId)) {
        m_records[m_indexById.value(desktopId)].lastLaunchedMs = 0;
    }
    saveRecentHistory();
    rebuildRecentApps();
    emit appsChanged();
}

QVariantList AppIndexService::pinnedAppEntries(const QStringList &pinnedIds) const
{
    QVariantList out;
    for (const QString &id : pinnedIds) {
        if (m_indexById.contains(id)) {
            out.append(toVariantMap(m_records.at(m_indexById.value(id))));
        }
    }
    return out;
}

QVariantList AppIndexService::commandPaletteResults(const QString &query) const
{
    QVariantList results;
    const QString trimmed = query.trimmed();

    static const QRegularExpression mathHintRx(QStringLiteral(R"(\d\s*[\+\-\*/\^%]\s*\d)"));
    if (trimmed.startsWith(QLatin1Char('=')) || trimmed.contains(mathHintRx)) {
        const QString expr = trimmed.startsWith(QLatin1Char('=')) ? trimmed.mid(1) : trimmed;
        const QString answer = evaluateMath(expr);
        if (!answer.isEmpty()) {
            results.append(QVariantMap{
                {QStringLiteral("kind"), QStringLiteral("math")},
                {QStringLiteral("title"), answer},
                {QStringLiteral("subtitle"), QStringLiteral("Copy result for %1").arg(expr.trimmed())},
                {QStringLiteral("icon"), QStringLiteral("accessories-calculator")},
                {QStringLiteral("action"), QStringLiteral("copy:") + answer},
            });
        }
    }

    const QList<QVariantMap> quickActions = {
        {{QStringLiteral("kind"), QStringLiteral("action")}, {QStringLiteral("title"), QStringLiteral("Krane Settings")}, {QStringLiteral("subtitle"), QStringLiteral("Appearance, fonts, icon themes, bottom panel & animations")}, {QStringLiteral("icon"), QStringLiteral("preferences-desktop-theme")}, {QStringLiteral("action"), QStringLiteral("open-settings")}},
        {{QStringLiteral("kind"), QStringLiteral("action")}, {QStringLiteral("title"), QStringLiteral("Panel Settings")}, {QStringLiteral("subtitle"), QStringLiteral("Visibility, auto-hide, intelligent hide, floating & size")}, {QStringLiteral("icon"), QStringLiteral("preferences-desktop-display")}, {QStringLiteral("action"), QStringLiteral("open-settings:panel")}},
        {{QStringLiteral("kind"), QStringLiteral("action")}, {QStringLiteral("title"), QStringLiteral("Animation Settings")}, {QStringLiteral("subtitle"), QStringLiteral("Motion intensity, speed, and Reduce Motion")}, {QStringLiteral("icon"), QStringLiteral("preferences-desktop-effects")}, {QStringLiteral("action"), QStringLiteral("open-settings:animations")}},
        {{QStringLiteral("kind"), QStringLiteral("action")}, {QStringLiteral("title"), QStringLiteral("Weather Settings")}, {QStringLiteral("subtitle"), QStringLiteral("Choose city, temperature unit (°C/°F) & refresh rate")}, {QStringLiteral("icon"), QStringLiteral("weather-few-clouds")}, {QStringLiteral("action"), QStringLiteral("open-settings:weather")}},
        {{QStringLiteral("kind"), QStringLiteral("action")}, {QStringLiteral("title"), QStringLiteral("Toggle Control Center")}, {QStringLiteral("subtitle"), QStringLiteral("Audio, Wi-Fi, Bluetooth, Brightness, Rotation")}, {QStringLiteral("icon"), QStringLiteral("preferences-system")}, {QStringLiteral("action"), QStringLiteral("toggle-control")}},
        {{QStringLiteral("kind"), QStringLiteral("action")}, {QStringLiteral("title"), QStringLiteral("Toggle Notifications")}, {QStringLiteral("subtitle"), QStringLiteral("Open right-edge Notification Center")}, {QStringLiteral("icon"), QStringLiteral("preferences-desktop-notification-bell")}, {QStringLiteral("action"), QStringLiteral("toggle-notifications")}},
        {{QStringLiteral("kind"), QStringLiteral("action")}, {QStringLiteral("title"), QStringLiteral("Toggle Do Not Disturb")}, {QStringLiteral("subtitle"), QStringLiteral("Silence notification popups")}, {QStringLiteral("icon"), QStringLiteral("notifications-disabled")}, {QStringLiteral("action"), QStringLiteral("toggle-dnd")}},
        {{QStringLiteral("kind"), QStringLiteral("action")}, {QStringLiteral("title"), QStringLiteral("Rotate Screen")}, {QStringLiteral("subtitle"), QStringLiteral("Cycle portrait / landscape orientation")}, {QStringLiteral("icon"), QStringLiteral("object-rotate-right")}, {QStringLiteral("action"), QStringLiteral("rotate-next")}},
        {{QStringLiteral("kind"), QStringLiteral("action")}, {QStringLiteral("title"), QStringLiteral("Toggle Auto-Rotate")}, {QStringLiteral("subtitle"), QStringLiteral("Use tablet accelerometer via iio-sensor-proxy")}, {QStringLiteral("icon"), QStringLiteral("rotation-allowed")}, {QStringLiteral("action"), QStringLiteral("toggle-autorotate")}},
        {{QStringLiteral("kind"), QStringLiteral("action")}, {QStringLiteral("title"), QStringLiteral("Toggle On-Screen Keyboard")}, {QStringLiteral("subtitle"), QStringLiteral("Show or hide touch virtual keyboard")}, {QStringLiteral("icon"), QStringLiteral("input-keyboard")}, {QStringLiteral("action"), QStringLiteral("toggle-keyboard")}},
        {{QStringLiteral("kind"), QStringLiteral("action")}, {QStringLiteral("title"), QStringLiteral("Lock Screen")}, {QStringLiteral("subtitle"), QStringLiteral("Lock the active session")}, {QStringLiteral("icon"), QStringLiteral("system-lock-screen")}, {QStringLiteral("action"), QStringLiteral("lock-screen")}},
        {{QStringLiteral("kind"), QStringLiteral("action")}, {QStringLiteral("title"), QStringLiteral("Next Wallpaper")}, {QStringLiteral("subtitle"), QStringLiteral("Cycle desktop background image")}, {QStringLiteral("icon"), QStringLiteral("preferences-desktop-wallpaper")}, {QStringLiteral("action"), QStringLiteral("next-wallpaper")}},
        {{QStringLiteral("kind"), QStringLiteral("action")}, {QStringLiteral("title"), QStringLiteral("Toggle Desktop Widgets")}, {QStringLiteral("subtitle"), QStringLiteral("Show or hide clock, stats & media widgets")}, {QStringLiteral("icon"), QStringLiteral("preferences-desktop")}, {QStringLiteral("action"), QStringLiteral("toggle-widgets")}},
        {{QStringLiteral("kind"), QStringLiteral("action")}, {QStringLiteral("title"), QStringLiteral("Edit Widget Layout")}, {QStringLiteral("subtitle"), QStringLiteral("Drag desktop widgets to snap positions")}, {QStringLiteral("icon"), QStringLiteral("transform-move")}, {QStringLiteral("action"), QStringLiteral("edit-widgets")}},
        {{QStringLiteral("kind"), QStringLiteral("action")}, {QStringLiteral("title"), QStringLiteral("Toggle Mute")}, {QStringLiteral("subtitle"), QStringLiteral("Mute or unmute PipeWire default sink")}, {QStringLiteral("icon"), QStringLiteral("audio-volume-muted")}, {QStringLiteral("action"), QStringLiteral("toggle-mute")}},
        {{QStringLiteral("kind"), QStringLiteral("action")}, {QStringLiteral("title"), QStringLiteral("Reload App Index")}, {QStringLiteral("subtitle"), QStringLiteral("Rescan installed .desktop entries")}, {QStringLiteral("icon"), QStringLiteral("view-refresh")}, {QStringLiteral("action"), QStringLiteral("rescan-apps")}},
    };

    const QString lower = trimmed.toLower();
    for (const QVariantMap &act : quickActions) {
        if (lower.isEmpty() ||
            act.value(QStringLiteral("title")).toString().toLower().contains(lower) ||
            act.value(QStringLiteral("subtitle")).toString().toLower().contains(lower)) {
            results.append(act);
        }
    }

    const QVariantList apps = filterApps(trimmed);
    const int limit = qMin(8, apps.size());
    for (int i = 0; i < limit; ++i) {
        QVariantMap app = apps.at(i).toMap();
        app.insert(QStringLiteral("kind"), QStringLiteral("app"));
        app.insert(QStringLiteral("title"), app.value(QStringLiteral("name")));
        app.insert(QStringLiteral("subtitle"), app.value(QStringLiteral("comment")).toString().isEmpty()
            ? app.value(QStringLiteral("category"))
            : app.value(QStringLiteral("comment")));
        app.insert(QStringLiteral("action"), QStringLiteral("app:") + app.value(QStringLiteral("desktopId")).toString());
        results.append(app);
    }

    return results;
}

bool AppIndexService::launchApp(const QString &desktopId)
{
    if (!m_indexById.contains(desktopId)) {
        emit launchFailed(QStringLiteral("Application not found: %1").arg(desktopId));
        return false;
    }
    AppRecord &rec = m_records[m_indexById.value(desktopId)];
    const QString cleaned = QString::fromStdString(utils::stripDesktopFieldCodes(rec.exec.toStdString()));
    if (cleaned.isEmpty()) {
        emit launchFailed(QStringLiteral("Invalid Exec entry for %1").arg(rec.name));
        return false;
    }

    const QStringList parts = QProcess::splitCommand(cleaned);
    if (parts.isEmpty()) {
        emit launchFailed(QStringLiteral("Could not parse command for %1").arg(rec.name));
        return false;
    }

    const QString workDir = (!rec.workingDir.isEmpty() && QDir(rec.workingDir).exists()) ? rec.workingDir : QString();
    bool ok = false;
    if (rec.terminal) {
        static const QStringList terminals = {
            QStringLiteral("qterminal"),
            QStringLiteral("lxterminal"),
            QStringLiteral("alacritty"),
            QStringLiteral("kitty"),
            QStringLiteral("konsole"),
            QStringLiteral("xterm"),
        };
        for (const QString &term : terminals) {
            if (!QStandardPaths::findExecutable(term).isEmpty()) {
                ok = QProcess::startDetached(term, QStringList{QStringLiteral("-e")} + parts, workDir);
                if (ok) break;
            }
        }
    } else {
        ok = QProcess::startDetached(parts.first(), parts.mid(1), workDir);
    }

    if (ok) {
        const qint64 nowMs = QDateTime::currentMSecsSinceEpoch();
        rec.launchCount += 1;
        rec.lastLaunchedMs = nowMs;
        m_launchCounts.insert(rec.desktopId, rec.launchCount);
        m_lastLaunchedMs.insert(rec.desktopId, nowMs);
        saveRecentHistory();
        rebuildRecentApps();
        emit appsChanged();
    } else {
        emit launchFailed(QStringLiteral("Failed to launch %1").arg(rec.name));
    }
    return ok;
}

bool AppIndexService::launchCommand(const QString &command)
{
    const QStringList parts = QProcess::splitCommand(command);
    if (parts.isEmpty()) return false;
    const bool ok = QProcess::startDetached(parts.first(), parts.mid(1));
    if (!ok) {
        emit launchFailed(QStringLiteral("Failed to run command: %1").arg(parts.first()));
    }
    return ok;
}

QString AppIndexService::evaluateMath(const QString &expression) const
{
    double result = 0.0;
    if (!utils::MathEvaluator::evaluate(expression.toStdString(), result)) {
        return {};
    }

    if (std::abs(result - std::round(result)) < 1e-9 && std::abs(result) < 1e15) {
        return QString::number(static_cast<qlonglong>(std::llround(result)));
    }
    return QString::number(result, 'g', 10);
}

bool AppIndexService::copyToClipboard(const QString &text) const
{
    QClipboard *clip = QGuiApplication::clipboard();
    if (!clip) return false;
    clip->setText(text, QClipboard::Clipboard);
    if (clip->supportsSelection()) {
        clip->setText(text, QClipboard::Selection);
    }
    return true;
}

QString AppIndexService::normalizeCategory(const QString &rawCategories)
{
    const QStringList cats = rawCategories.split(QLatin1Char(';'), Qt::SkipEmptyParts);
    for (const QString &c : cats) {
        if (c == QStringLiteral("Network")) return QStringLiteral("Internet");
        if (c == QStringLiteral("AudioVideo") || c == QStringLiteral("Audio") || c == QStringLiteral("Video"))
            return QStringLiteral("Media");
        if (c == QStringLiteral("Development")) return QStringLiteral("Dev");
        if (c == QStringLiteral("Graphics")) return QStringLiteral("Graphics");
        if (c == QStringLiteral("Office")) return QStringLiteral("Office");
        if (c == QStringLiteral("Game")) return QStringLiteral("Games");
        if (c == QStringLiteral("Settings")) return QStringLiteral("Settings");
        if (c == QStringLiteral("System")) return QStringLiteral("System");
        if (c == QStringLiteral("Utility")) return QStringLiteral("Utilities");
    }
    return QStringLiteral("Other");
}

QVariantMap AppIndexService::toVariantMap(const AppRecord &rec)
{
    return QVariantMap{
        {QStringLiteral("desktopId"), rec.desktopId},
        {QStringLiteral("name"), rec.name},
        {QStringLiteral("genericName"), rec.genericName},
        {QStringLiteral("comment"), rec.comment},
        {QStringLiteral("icon"), rec.icon.isEmpty() ? QStringLiteral("application-x-executable") : rec.icon},
        {QStringLiteral("category"), rec.category},
        {QStringLiteral("launchCount"), rec.launchCount},
        {QStringLiteral("lastLaunchedMs"), static_cast<double>(rec.lastLaunchedMs)},
        {QStringLiteral("lastLaunchedText"), formatLastLaunched(rec.lastLaunchedMs)},
    };
}

int AppIndexService::matchScore(const AppRecord &rec, const QString &queryLower)
{
    const QString nameLower = rec.name.toLower();
    if (nameLower == queryLower) return 200 + rec.launchCount;
    if (nameLower.startsWith(queryLower)) return 140 + rec.launchCount;
    if (nameLower.contains(queryLower)) return 100 + rec.launchCount;
    if (rec.genericName.toLower().contains(queryLower)) return 60 + rec.launchCount;
    if (rec.comment.toLower().contains(queryLower)) return 40 + rec.launchCount;
    if (rec.desktopId.toLower().contains(queryLower)) return 30 + rec.launchCount;

    int qi = 0;
    for (int i = 0; i < nameLower.size() && qi < queryLower.size(); ++i) {
        if (nameLower.at(i) == queryLower.at(qi)) ++qi;
    }
    return (qi == queryLower.size()) ? (15 + rec.launchCount) : 0;
}

} // namespace krane
