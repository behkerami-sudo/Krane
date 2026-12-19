#include "AppIndexService.h"

#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QProcess>
#include <QRegularExpression>
#include <QSet>
#include <QStandardPaths>
#include <QTextStream>
#include <algorithm>
#include <cmath>

namespace krane {

namespace {

// Minimal recursive-descent arithmetic evaluator for Command Palette (`= 12 * (4+3)`).
class MathParser {
public:
    explicit MathParser(const QString &expr) : m_expr(expr) {}

    bool parse(double &result)
    {
        skipWs();
        if (m_pos >= m_expr.size()) return false;
        bool ok = true;
        result = parseAddSub(ok);
        skipWs();
        return ok && m_pos == m_expr.size() && std::isfinite(result);
    }

private:
    void skipWs()
    {
        while (m_pos < m_expr.size() && m_expr.at(m_pos).isSpace()) ++m_pos;
    }

    double parseAddSub(bool &ok)
    {
        double v = parseMulDiv(ok);
        while (ok) {
            skipWs();
            if (m_pos < m_expr.size() && m_expr.at(m_pos) == QLatin1Char('+')) {
                ++m_pos;
                v += parseMulDiv(ok);
            } else if (m_pos < m_expr.size() && m_expr.at(m_pos) == QLatin1Char('-')) {
                ++m_pos;
                v -= parseMulDiv(ok);
            } else {
                break;
            }
        }
        return v;
    }

    double parseMulDiv(bool &ok)
    {
        double v = parseUnary(ok);
        while (ok) {
            skipWs();
            if (m_pos < m_expr.size() && m_expr.at(m_pos) == QLatin1Char('*')) {
                ++m_pos;
                v *= parseUnary(ok);
            } else if (m_pos < m_expr.size() && m_expr.at(m_pos) == QLatin1Char('/')) {
                ++m_pos;
                const double denom = parseUnary(ok);
                if (denom == 0.0) {
                    ok = false;
                    return 0.0;
                }
                v /= denom;
            } else if (m_pos < m_expr.size() && m_expr.at(m_pos) == QLatin1Char('%')) {
                ++m_pos;
                const double denom = parseUnary(ok);
                if (denom == 0.0) {
                    ok = false;
                    return 0.0;
                }
                v = std::fmod(v, denom);
            } else {
                break;
            }
        }
        return v;
    }

    double parseUnary(bool &ok)
    {
        skipWs();
        if (m_pos < m_expr.size() && m_expr.at(m_pos) == QLatin1Char('-')) {
            ++m_pos;
            return -parseUnary(ok);
        }
        if (m_pos < m_expr.size() && m_expr.at(m_pos) == QLatin1Char('+')) {
            ++m_pos;
            return parseUnary(ok);
        }
        return parsePower(ok);
    }

    double parsePower(bool &ok)
    {
        double base = parsePrimary(ok);
        skipWs();
        if (ok && m_pos < m_expr.size() && m_expr.at(m_pos) == QLatin1Char('^')) {
            ++m_pos;
            const double exp = parseUnary(ok);
            base = std::pow(base, exp);
        }
        return base;
    }

    double parsePrimary(bool &ok)
    {
        skipWs();
        if (m_pos < m_expr.size() && m_expr.at(m_pos) == QLatin1Char('(')) {
            ++m_pos;
            const double v = parseAddSub(ok);
            skipWs();
            if (m_pos >= m_expr.size() || m_expr.at(m_pos) != QLatin1Char(')')) {
                ok = false;
                return 0.0;
            }
            ++m_pos;
            return v;
        }

        const int start = m_pos;
        bool hasDot = false;
        while (m_pos < m_expr.size()) {
            const QChar c = m_expr.at(m_pos);
            if (c.isDigit()) {
                ++m_pos;
            } else if (c == QLatin1Char('.') && !hasDot) {
                hasDot = true;
                ++m_pos;
            } else {
                break;
            }
        }
        if (m_pos == start) {
            ok = false;
            return 0.0;
        }
        return m_expr.mid(start, m_pos - start).toDouble(&ok);
    }

    QString m_expr;
    int m_pos = 0;
};

} // namespace

AppIndexService::AppIndexService(QObject *parent)
    : QObject(parent)
{
    rescan();
}

void AppIndexService::rescan()
{
    m_records.clear();
    m_indexById.clear();

    QStringList searchDirs = QStandardPaths::standardLocations(QStandardPaths::ApplicationsLocation);
    const QString fallbackSys = QStringLiteral("/usr/share/applications");
    if (!searchDirs.contains(fallbackSys)) {
        searchDirs.append(fallbackSys);
    }

    QSet<QString> seenIds;
    QSet<QString> categorySet;

    for (const QString &dirPath : searchDirs) {
        QDir dir(dirPath);
        if (!dir.exists()) continue;

        const QFileInfoList entries = dir.entryInfoList(
            {QStringLiteral("*.desktop")},
            QDir::Files | QDir::Readable,
            QDir::Name
        );

        for (const QFileInfo &info : entries) {
            const QString desktopId = info.fileName();
            if (seenIds.contains(desktopId)) continue;
            seenIds.insert(desktopId);

            QFile file(info.absoluteFilePath());
            if (!file.open(QIODevice::ReadOnly | QIODevice::Text)) continue;

            bool inDesktopEntry = false;
            bool hidden = false;
            bool noDisplay = false;
            QString type;
            AppRecord rec;
            rec.desktopId = desktopId;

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
                else if (key == QStringLiteral("Name") && rec.name.isEmpty()) rec.name = val;
                else if (key == QStringLiteral("GenericName") && rec.genericName.isEmpty()) rec.genericName = val;
                else if (key == QStringLiteral("Comment") && rec.comment.isEmpty()) rec.comment = val;
                else if (key == QStringLiteral("Exec")) rec.exec = val;
                else if (key == QStringLiteral("Icon")) rec.icon = val;
                else if (key == QStringLiteral("Categories")) rec.category = normalizeCategory(val);
                else if (key == QStringLiteral("Path")) rec.workingDir = val;
                else if (key == QStringLiteral("Terminal")) rec.terminal = (val == QStringLiteral("true"));
            }

            if (type != QStringLiteral("Application") || hidden || noDisplay || rec.name.isEmpty() || rec.exec.isEmpty()) {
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

    // 1. Instant math evaluation if prefixed with "=" or looks like an expression
    if (trimmed.startsWith(QLatin1Char('=')) || trimmed.contains(QRegularExpression(QStringLiteral(R"(\d\s*[\+\-\*/\^%]\s*\d)")))) {
        const QString expr = trimmed.startsWith(QLatin1Char('=')) ? trimmed.mid(1) : trimmed;
        const QString answer = evaluateMath(expr);
        if (!answer.isEmpty()) {
            results.append(QVariantMap{
                {QStringLiteral("kind"), QStringLiteral("math")},
                {QStringLiteral("title"), answer},
                {QStringLiteral("subtitle"), QStringLiteral("Result for %1").arg(expr.trimmed())},
                {QStringLiteral("icon"), QStringLiteral("accessories-calculator")},
                {QStringLiteral("action"), QStringLiteral("copy:") + answer},
            });
        }
    }

    // 2. Built-in quick shell actions
    const QList<QVariantMap> quickActions = {
        {{QStringLiteral("kind"), QStringLiteral("action")}, {QStringLiteral("title"), QStringLiteral("Toggle Control Center")}, {QStringLiteral("subtitle"), QStringLiteral("Audio, Wi-Fi, Bluetooth, Brightness")}, {QStringLiteral("icon"), QStringLiteral("preferences-system")}, {QStringLiteral("action"), QStringLiteral("toggle-control")}},
        {{QStringLiteral("kind"), QStringLiteral("action")}, {QStringLiteral("title"), QStringLiteral("Toggle Notifications")}, {QStringLiteral("subtitle"), QStringLiteral("Open right-edge Notification Center")}, {QStringLiteral("icon"), QStringLiteral("preferences-desktop-notification-bell")}, {QStringLiteral("action"), QStringLiteral("toggle-notifications")}},
        {{QStringLiteral("kind"), QStringLiteral("action")}, {QStringLiteral("title"), QStringLiteral("Toggle Do Not Disturb")}, {QStringLiteral("subtitle"), QStringLiteral("Silence notification popups")}, {QStringLiteral("icon"), QStringLiteral("notifications-disabled")}, {QStringLiteral("action"), QStringLiteral("toggle-dnd")}},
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

    // 3. Matching desktop applications (cap to top 8 for snappy rendering)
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
    if (!m_indexById.contains(desktopId)) return false;
    AppRecord &rec = m_records[m_indexById.value(desktopId)];
    const QString cleaned = stripFieldCodes(rec.exec);
    if (cleaned.isEmpty()) return false;

    const QStringList parts = QProcess::splitCommand(cleaned);
    if (parts.isEmpty()) return false;

    bool ok = false;
    if (rec.terminal) {
        ok = QProcess::startDetached(QStringLiteral("qterminal"), QStringList{QStringLiteral("-e")} + parts, rec.workingDir);
        if (!ok) {
            ok = QProcess::startDetached(QStringLiteral("xterm"), QStringList{QStringLiteral("-e")} + parts, rec.workingDir);
        }
    } else {
        ok = QProcess::startDetached(parts.first(), parts.mid(1), rec.workingDir);
    }

    if (ok) {
        rec.launchCount += 1;
    }
    return ok;
}

bool AppIndexService::launchCommand(const QString &command)
{
    const QStringList parts = QProcess::splitCommand(command);
    if (parts.isEmpty()) return false;
    return QProcess::startDetached(parts.first(), parts.mid(1));
}

QString AppIndexService::evaluateMath(const QString &expression) const
{
    double result = 0.0;
    MathParser parser(expression);
    if (!parser.parse(result)) return {};

    if (std::abs(result - std::round(result)) < 1e-9 && std::abs(result) < 1e15) {
        return QString::number(static_cast<qlonglong>(std::llround(result)));
    }
    return QString::number(result, 'g', 10);
}

QString AppIndexService::stripFieldCodes(const QString &execLine)
{
    QString out = execLine;
    out.replace(QRegularExpression(QStringLiteral(R"(%[fFuUdDnNickvm])")), QString());
    out.replace(QStringLiteral("%%"), QStringLiteral("%"));
    return out.simplified();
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

    // Lightweight subsequence fuzzy match against app name
    int qi = 0;
    for (int i = 0; i < nameLower.size() && qi < queryLower.size(); ++i) {
        if (nameLower.at(i) == queryLower.at(qi)) ++qi;
    }
    return (qi == queryLower.size()) ? (15 + rec.launchCount) : 0;
}

} // namespace krane
