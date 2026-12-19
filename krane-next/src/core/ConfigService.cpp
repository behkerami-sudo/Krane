#include "ConfigService.h"

#include <QDir>
#include <QFile>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QSaveFile>
#include <QStandardPaths>
#include <algorithm>

namespace krane {

ConfigService::ConfigService(QObject *parent)
    : QObject(parent)
{
    m_saveTimer.setSingleShot(true);
    m_saveTimer.setInterval(250);
    connect(&m_saveTimer, &QTimer::timeout, this, &ConfigService::save);

    connect(&m_slideshowTimer, &QTimer::timeout, this, &ConfigService::nextWallpaper);

    // Sensible Remix-style default pinned desktop IDs for Arch + LXQt
    m_pinnedApps = {
        QStringLiteral("pcmanfm-qt.desktop"),
        QStringLiteral("qterminal.desktop"),
        QStringLiteral("firefox.desktop"),
        QStringLiteral("lxqt-config.desktop"),
    };

    m_wallpaperDir = QStandardPaths::writableLocation(QStandardPaths::PicturesLocation)
        + QStringLiteral("/Wallpapers");

    ensureDefaultWidgets();
    load();
    updateSlideshowTimer();
}

QString ConfigService::configFilePath() const
{
    const QString base = QStandardPaths::writableLocation(QStandardPaths::ConfigLocation);
    return base + QStringLiteral("/krane-next/config.json");
}

void ConfigService::ensureDefaultWidgets()
{
    if (!m_widgetState.contains(QStringLiteral("clock"))) {
        m_widgetState.insert(QStringLiteral("clock"), QVariantMap{
            {QStringLiteral("enabled"), true},
            {QStringLiteral("x"), 0.035},
            {QStringLiteral("y"), 0.055},
        });
    }
    if (!m_widgetState.contains(QStringLiteral("sysmon"))) {
        m_widgetState.insert(QStringLiteral("sysmon"), QVariantMap{
            {QStringLiteral("enabled"), true},
            {QStringLiteral("x"), 0.035},
            {QStringLiteral("y"), 0.25},
        });
    }
    if (!m_widgetState.contains(QStringLiteral("media"))) {
        m_widgetState.insert(QStringLiteral("media"), QVariantMap{
            {QStringLiteral("enabled"), true},
            {QStringLiteral("x"), 0.035},
            {QStringLiteral("y"), 0.44},
        });
    }
}

void ConfigService::load()
{
    QFile file(configFilePath());
    if (!file.exists()) {
        save();
        return;
    }
    if (!file.open(QIODevice::ReadOnly)) {
        return;
    }

    QJsonParseError err{};
    const QJsonDocument doc = QJsonDocument::fromJson(file.readAll(), &err);
    if (err.error != QJsonParseError::NoError || !doc.isObject()) {
        return;
    }

    const QJsonObject root = doc.object();

    if (root.contains(QStringLiteral("pinnedApps")) && root.value(QStringLiteral("pinnedApps")).isArray()) {
        QStringList pins;
        const QJsonArray arr = root.value(QStringLiteral("pinnedApps")).toArray();
        for (const QJsonValue &v : arr) {
            if (v.isString()) {
                pins.append(v.toString());
            }
        }
        m_pinnedApps = pins;
    }

    m_panelHeight = qBound(40, root.value(QStringLiteral("panelHeight")).toInt(m_panelHeight), 64);
    m_showWindowLabels = root.value(QStringLiteral("showWindowLabels")).toBool(m_showWindowLabels);
    m_use24HourClock = root.value(QStringLiteral("use24HourClock")).toBool(m_use24HourClock);
    m_doNotDisturb = root.value(QStringLiteral("doNotDisturb")).toBool(m_doNotDisturb);
    if (root.contains(QStringLiteral("accentColor"))) {
        m_accentColor = root.value(QStringLiteral("accentColor")).toString(m_accentColor);
    }

    m_wallpaperPath = root.value(QStringLiteral("wallpaperPath")).toString(m_wallpaperPath);
    m_wallpaperFit = root.value(QStringLiteral("wallpaperFit")).toString(m_wallpaperFit);
    if (root.contains(QStringLiteral("wallpaperDir"))) {
        m_wallpaperDir = root.value(QStringLiteral("wallpaperDir")).toString(m_wallpaperDir);
    }
    m_slideshowSeconds = qMax(0, root.value(QStringLiteral("slideshowSeconds")).toInt(m_slideshowSeconds));
    m_showWidgets = root.value(QStringLiteral("showWidgets")).toBool(m_showWidgets);

    if (root.contains(QStringLiteral("widgets")) && root.value(QStringLiteral("widgets")).isObject()) {
        const QJsonObject widgets = root.value(QStringLiteral("widgets")).toObject();
        for (auto it = widgets.begin(); it != widgets.end(); ++it) {
            if (it.value().isObject()) {
                m_widgetState.insert(it.key(), it.value().toObject().toVariantMap());
            }
        }
    }

    ensureDefaultWidgets();
    updateSlideshowTimer();

    emit pinnedAppsChanged();
    emit panelHeightChanged();
    emit showWindowLabelsChanged();
    emit use24HourClockChanged();
    emit doNotDisturbChanged();
    emit accentColorChanged();
    emit wallpaperPathChanged();
    emit wallpaperFitChanged();
    emit wallpaperDirChanged();
    emit slideshowSecondsChanged();
    emit showWidgetsChanged();
    emit widgetStateChanged();
}

void ConfigService::save() const
{
    const QString path = configFilePath();
    QDir().mkpath(QFileInfo(path).absolutePath());

    QJsonObject root;
    root.insert(QStringLiteral("pinnedApps"), QJsonArray::fromStringList(m_pinnedApps));
    root.insert(QStringLiteral("panelHeight"), m_panelHeight);
    root.insert(QStringLiteral("showWindowLabels"), m_showWindowLabels);
    root.insert(QStringLiteral("use24HourClock"), m_use24HourClock);
    root.insert(QStringLiteral("doNotDisturb"), m_doNotDisturb);
    root.insert(QStringLiteral("accentColor"), m_accentColor);
    root.insert(QStringLiteral("wallpaperPath"), m_wallpaperPath);
    root.insert(QStringLiteral("wallpaperFit"), m_wallpaperFit);
    root.insert(QStringLiteral("wallpaperDir"), m_wallpaperDir);
    root.insert(QStringLiteral("slideshowSeconds"), m_slideshowSeconds);
    root.insert(QStringLiteral("showWidgets"), m_showWidgets);

    QJsonObject widgets;
    for (auto it = m_widgetState.constBegin(); it != m_widgetState.constEnd(); ++it) {
        widgets.insert(it.key(), QJsonObject::fromVariantMap(it.value().toMap()));
    }
    root.insert(QStringLiteral("widgets"), widgets);

    QSaveFile file(path);
    if (!file.open(QIODevice::WriteOnly | QIODevice::Truncate)) {
        return;
    }
    file.write(QJsonDocument(root).toJson(QJsonDocument::Indented));
    file.commit();
}

void ConfigService::scheduleSave()
{
    m_saveTimer.start();
}

void ConfigService::setPinnedApps(const QStringList &apps)
{
    if (m_pinnedApps == apps) return;
    m_pinnedApps = apps;
    emit pinnedAppsChanged();
    scheduleSave();
}

void ConfigService::togglePin(const QString &desktopId)
{
    if (m_pinnedApps.contains(desktopId)) {
        m_pinnedApps.removeAll(desktopId);
    } else {
        m_pinnedApps.append(desktopId);
    }
    emit pinnedAppsChanged();
    scheduleSave();
}

bool ConfigService::isPinned(const QString &desktopId) const
{
    return m_pinnedApps.contains(desktopId);
}

void ConfigService::setPanelHeight(int height)
{
    height = qBound(40, height, 64);
    if (m_panelHeight == height) return;
    m_panelHeight = height;
    emit panelHeightChanged();
    scheduleSave();
}

void ConfigService::setShowWindowLabels(bool show)
{
    if (m_showWindowLabels == show) return;
    m_showWindowLabels = show;
    emit showWindowLabelsChanged();
    scheduleSave();
}

void ConfigService::setUse24HourClock(bool use24)
{
    if (m_use24HourClock == use24) return;
    m_use24HourClock = use24;
    emit use24HourClockChanged();
    scheduleSave();
}

void ConfigService::setDoNotDisturb(bool dnd)
{
    if (m_doNotDisturb == dnd) return;
    m_doNotDisturb = dnd;
    emit doNotDisturbChanged();
    scheduleSave();
}

void ConfigService::setAccentColor(const QString &color)
{
    if (m_accentColor == color || color.isEmpty()) return;
    m_accentColor = color;
    emit accentColorChanged();
    scheduleSave();
}

void ConfigService::setWallpaperPath(const QString &path)
{
    if (m_wallpaperPath == path) return;
    m_wallpaperPath = path;
    emit wallpaperPathChanged();
    scheduleSave();
}

void ConfigService::setWallpaperFit(const QString &fit)
{
    if (m_wallpaperFit == fit) return;
    m_wallpaperFit = fit;
    emit wallpaperFitChanged();
    scheduleSave();
}

void ConfigService::setWallpaperDir(const QString &dir)
{
    if (m_wallpaperDir == dir) return;
    m_wallpaperDir = dir;
    emit wallpaperDirChanged();
    updateSlideshowTimer();
    scheduleSave();
}

void ConfigService::setSlideshowSeconds(int seconds)
{
    seconds = qMax(0, seconds);
    if (m_slideshowSeconds == seconds) return;
    m_slideshowSeconds = seconds;
    emit slideshowSecondsChanged();
    updateSlideshowTimer();
    scheduleSave();
}

void ConfigService::setShowWidgets(bool show)
{
    if (m_showWidgets == show) return;
    m_showWidgets = show;
    if (!show) {
        m_editWidgets = false;
        emit editWidgetsChanged();
    }
    emit showWidgetsChanged();
    scheduleSave();
}

void ConfigService::setEditWidgets(bool edit)
{
    if (m_editWidgets == edit) return;
    m_editWidgets = edit;
    emit editWidgetsChanged();
}

void ConfigService::setWidgetPosition(const QString &widgetId, double normX, double normY)
{
    QVariantMap entry = m_widgetState.value(widgetId).toMap();
    entry.insert(QStringLiteral("x"), qBound(0.0, normX, 0.92));
    entry.insert(QStringLiteral("y"), qBound(0.0, normY, 0.88));
    if (!entry.contains(QStringLiteral("enabled"))) {
        entry.insert(QStringLiteral("enabled"), true);
    }
    m_widgetState.insert(widgetId, entry);
    emit widgetStateChanged();
    scheduleSave();
}

void ConfigService::setWidgetEnabled(const QString &widgetId, bool enabled)
{
    QVariantMap entry = m_widgetState.value(widgetId).toMap();
    entry.insert(QStringLiteral("enabled"), enabled);
    m_widgetState.insert(widgetId, entry);
    emit widgetStateChanged();
    scheduleSave();
}

QVariantMap ConfigService::widgetConfig(const QString &widgetId) const
{
    return m_widgetState.value(widgetId).toMap();
}

QStringList ConfigService::scanWallpaperDirectory() const
{
    QStringList dirs;
    if (!m_wallpaperDir.isEmpty()) {
        dirs << m_wallpaperDir;
    }
    dirs << QStringLiteral("/usr/share/backgrounds")
         << QStringLiteral("/usr/share/lxqt/wallpapers");

    const QStringList filters = {
        QStringLiteral("*.jpg"),
        QStringLiteral("*.jpeg"),
        QStringLiteral("*.png"),
        QStringLiteral("*.webp"),
    };

    QStringList files;
    for (const QString &dirPath : dirs) {
        QDir dir(dirPath);
        if (!dir.exists()) continue;
        const QFileInfoList entries = dir.entryInfoList(filters, QDir::Files, QDir::Name);
        for (const QFileInfo &info : entries) {
            files.append(info.absoluteFilePath());
        }
        if (!files.isEmpty()) break;
    }
    return files;
}

void ConfigService::nextWallpaper()
{
    const QStringList files = scanWallpaperDirectory();
    if (files.isEmpty()) return;

    const int currentIdx = files.indexOf(m_wallpaperPath);
    const int nextIdx = (currentIdx + 1) % files.size();
    setWallpaperPath(files.at(nextIdx));
}

void ConfigService::cycleWallpaperFit()
{
    static const QStringList modes = {
        QStringLiteral("crop"),
        QStringLiteral("fit"),
        QStringLiteral("stretch"),
    };
    const int idx = modes.indexOf(m_wallpaperFit);
    setWallpaperFit(modes.at((idx + 1) % modes.size()));
}

void ConfigService::updateSlideshowTimer()
{
    if (m_slideshowSeconds >= 10) {
        m_slideshowTimer.start(m_slideshowSeconds * 1000);
    } else {
        m_slideshowTimer.stop();
    }
}

} // namespace krane
