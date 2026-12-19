#include "ConfigService.h"
#include "CoreUtils.h"

#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QLoggingCategory>
#include <QSaveFile>
#include <QStandardPaths>
#include <algorithm>

namespace krane {

ConfigService::ConfigService(QObject *parent)
    : QObject(parent)
{
    m_saveTimer.setSingleShot(true);
    m_saveTimer.setInterval(250);
    connect(&m_saveTimer, &QTimer::timeout, this, [this]() { save(); });

    connect(&m_slideshowTimer, &QTimer::timeout, this, &ConfigService::nextWallpaper);

    // Default pinned desktop IDs for Arch Linux ARM + LXQt 2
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

ConfigService::~ConfigService()
{
    if (m_saveTimer.isActive()) {
        m_saveTimer.stop();
    }
    if (m_dirty) {
        save();
    }
}

QString ConfigService::configFilePath() const
{
    const QString base = QStandardPaths::writableLocation(QStandardPaths::ConfigLocation);
    return base + QStringLiteral("/krane-next/config.json");
}

void ConfigService::setError(const QString &msg)
{
    if (m_lastError == msg) return;
    m_lastError = msg;
    if (!msg.isEmpty()) {
        qWarning() << "KraneNext ConfigService:" << msg;
    }
    emit errorChanged();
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
        setError(QStringLiteral("Cannot read config file: %1").arg(file.errorString()));
        return;
    }

    QJsonParseError err{};
    const QJsonDocument doc = QJsonDocument::fromJson(file.readAll(), &err);
    if (err.error != QJsonParseError::NoError || !doc.isObject()) {
        setError(QStringLiteral("Invalid config JSON at offset %1: %2").arg(err.offset).arg(err.errorString()));
        return;
    }

    setError(QString());
    const QJsonObject root = doc.object();

    const QStringList oldPinned = m_pinnedApps;
    const int oldPanelH = m_panelHeight;
    const bool oldLabels = m_showWindowLabels;
    const bool old24 = m_use24HourClock;
    const bool oldDnd = m_doNotDisturb;
    const QString oldAccent = m_accentColor;
    const QString oldWpPath = m_wallpaperPath;
    const QString oldWpFit = m_wallpaperFit;
    const QString oldWpDir = m_wallpaperDir;
    const int oldSlide = m_slideshowSeconds;
    const bool oldShowW = m_showWidgets;
    const QVariantMap oldWidgets = m_widgetState;
    const bool oldTouch = m_touchMode;
    const bool oldAnim = m_animationsEnabled;
    const bool oldAutoRot = m_autoRotate;
    const QString oldRot = m_rotation;
    const QString oldKbd = m_keyboardCommand;

    if (root.contains(QStringLiteral("pinnedApps")) && root.value(QStringLiteral("pinnedApps")).isArray()) {
        QStringList pins;
        const QJsonArray arr = root.value(QStringLiteral("pinnedApps")).toArray();
        for (const QJsonValue &v : arr) {
            if (v.isString() && !v.toString().trimmed().isEmpty()) {
                pins.append(v.toString().trimmed());
            }
        }
        m_pinnedApps = pins;
    }

    m_panelHeight = qBound(40, root.value(QStringLiteral("panelHeight")).toInt(m_panelHeight), 72);
    m_showWindowLabels = root.value(QStringLiteral("showWindowLabels")).toBool(m_showWindowLabels);
    m_use24HourClock = root.value(QStringLiteral("use24HourClock")).toBool(m_use24HourClock);
    m_doNotDisturb = root.value(QStringLiteral("doNotDisturb")).toBool(m_doNotDisturb);

    if (root.contains(QStringLiteral("accentColor"))) {
        const QString color = root.value(QStringLiteral("accentColor")).toString(m_accentColor).trimmed();
        if (utils::isValidHexColor(color.toStdString())) {
            m_accentColor = color;
        }
    }

    const QString wpPath = root.value(QStringLiteral("wallpaperPath")).toString(m_wallpaperPath).trimmed();
    m_wallpaperPath = (wpPath.isEmpty() || QFileInfo::exists(wpPath)) ? wpPath : QString();

    const QString wpFit = root.value(QStringLiteral("wallpaperFit")).toString(m_wallpaperFit).trimmed();
    if (utils::isValidWallpaperFit(wpFit.toStdString())) {
        m_wallpaperFit = wpFit;
    }

    if (root.contains(QStringLiteral("wallpaperDir"))) {
        m_wallpaperDir = root.value(QStringLiteral("wallpaperDir")).toString(m_wallpaperDir).trimmed();
    }
    m_slideshowSeconds = qMax(0, root.value(QStringLiteral("slideshowSeconds")).toInt(m_slideshowSeconds));
    m_showWidgets = root.value(QStringLiteral("showWidgets")).toBool(m_showWidgets);

    m_touchMode = root.value(QStringLiteral("touchMode")).toBool(m_touchMode);
    m_animationsEnabled = root.value(QStringLiteral("animationsEnabled")).toBool(m_animationsEnabled);
    m_autoRotate = root.value(QStringLiteral("autoRotate")).toBool(m_autoRotate);

    const QString rot = root.value(QStringLiteral("rotation")).toString(m_rotation).trimmed();
    if (utils::isValidRotation(rot.toStdString())) {
        m_rotation = rot;
    }
    m_keyboardCommand = root.value(QStringLiteral("keyboardCommand")).toString(m_keyboardCommand).trimmed();

    if (root.contains(QStringLiteral("widgets")) && root.value(QStringLiteral("widgets")).isObject()) {
        const QJsonObject widgets = root.value(QStringLiteral("widgets")).toObject();
        for (auto it = widgets.begin(); it != widgets.end(); ++it) {
            if (it.value().isObject()) {
                QVariantMap entry = it.value().toObject().toVariantMap();
                entry.insert(QStringLiteral("x"), qBound(0.0, entry.value(QStringLiteral("x"), 0.035).toDouble(), 0.92));
                entry.insert(QStringLiteral("y"), qBound(0.0, entry.value(QStringLiteral("y"), 0.055).toDouble(), 0.88));
                m_widgetState.insert(it.key(), entry);
            }
        }
    }

    ensureDefaultWidgets();
    updateSlideshowTimer();
    m_dirty = false;

    if (m_pinnedApps != oldPinned) emit pinnedAppsChanged();
    if (m_panelHeight != oldPanelH) emit panelHeightChanged();
    if (m_showWindowLabels != oldLabels) emit showWindowLabelsChanged();
    if (m_use24HourClock != old24) emit use24HourClockChanged();
    if (m_doNotDisturb != oldDnd) emit doNotDisturbChanged();
    if (m_accentColor != oldAccent) emit accentColorChanged();
    if (m_wallpaperPath != oldWpPath) emit wallpaperPathChanged();
    if (m_wallpaperFit != oldWpFit) emit wallpaperFitChanged();
    if (m_wallpaperDir != oldWpDir) emit wallpaperDirChanged();
    if (m_slideshowSeconds != oldSlide) emit slideshowSecondsChanged();
    if (m_showWidgets != oldShowW) emit showWidgetsChanged();
    if (m_widgetState != oldWidgets) emit widgetStateChanged();
    if (m_touchMode != oldTouch) emit touchModeChanged();
    if (m_animationsEnabled != oldAnim) emit animationsEnabledChanged();
    if (m_autoRotate != oldAutoRot) emit autoRotateChanged();
    if (m_rotation != oldRot) emit rotationChanged();
    if (m_keyboardCommand != oldKbd) emit keyboardCommandChanged();
}

bool ConfigService::save()
{
    const QString path = configFilePath();
    const QString dirPath = QFileInfo(path).absolutePath();
    if (!QDir().mkpath(dirPath)) {
        setError(QStringLiteral("Failed to create config directory: %1").arg(dirPath));
        return false;
    }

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
    root.insert(QStringLiteral("touchMode"), m_touchMode);
    root.insert(QStringLiteral("animationsEnabled"), m_animationsEnabled);
    root.insert(QStringLiteral("autoRotate"), m_autoRotate);
    root.insert(QStringLiteral("rotation"), m_rotation);
    root.insert(QStringLiteral("keyboardCommand"), m_keyboardCommand);

    QJsonObject widgets;
    for (auto it = m_widgetState.constBegin(); it != m_widgetState.constEnd(); ++it) {
        widgets.insert(it.key(), QJsonObject::fromVariantMap(it.value().toMap()));
    }
    root.insert(QStringLiteral("widgets"), widgets);

    QSaveFile file(path);
    if (!file.open(QIODevice::WriteOnly | QIODevice::Truncate)) {
        setError(QStringLiteral("Failed to open config file for writing: %1").arg(file.errorString()));
        return false;
    }
    const QByteArray payload = QJsonDocument(root).toJson(QJsonDocument::Indented);
    if (file.write(payload) != payload.size()) {
        file.cancelWriting();
        setError(QStringLiteral("Incomplete write to config file: %1").arg(file.errorString()));
        return false;
    }
    if (!file.commit()) {
        setError(QStringLiteral("Failed to commit config file: %1").arg(file.errorString()));
        return false;
    }

    m_dirty = false;
    setError(QString());
    return true;
}

void ConfigService::scheduleSave()
{
    m_dirty = true;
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
    if (desktopId.isEmpty()) return;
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
    height = qBound(40, height, 72);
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
    const QString trimmed = color.trimmed();
    if (m_accentColor == trimmed || !utils::isValidHexColor(trimmed.toStdString())) return;
    m_accentColor = trimmed;
    emit accentColorChanged();
    scheduleSave();
}

void ConfigService::setWallpaperPath(const QString &path)
{
    const QString trimmed = path.trimmed();
    if (m_wallpaperPath == trimmed) return;
    if (!trimmed.isEmpty() && !QFileInfo::exists(trimmed)) {
        setError(QStringLiteral("Wallpaper file not found: %1").arg(trimmed));
        return;
    }
    m_wallpaperPath = trimmed;
    emit wallpaperPathChanged();
    scheduleSave();
}

void ConfigService::setWallpaperFit(const QString &fit)
{
    const QString trimmed = fit.trimmed();
    if (m_wallpaperFit == trimmed || !utils::isValidWallpaperFit(trimmed.toStdString())) return;
    m_wallpaperFit = trimmed;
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
    if (!show && m_editWidgets) {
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

void ConfigService::setTouchMode(bool enabled)
{
    if (m_touchMode == enabled) return;
    m_touchMode = enabled;
    emit touchModeChanged();
    scheduleSave();
}

void ConfigService::setAnimationsEnabled(bool enabled)
{
    if (m_animationsEnabled == enabled) return;
    m_animationsEnabled = enabled;
    emit animationsEnabledChanged();
    scheduleSave();
}

void ConfigService::setAutoRotate(bool enabled)
{
    if (m_autoRotate == enabled) return;
    m_autoRotate = enabled;
    emit autoRotateChanged();
    scheduleSave();
}

void ConfigService::setRotation(const QString &rot)
{
    const QString trimmed = rot.trimmed().toLower();
    if (m_rotation == trimmed || !utils::isValidRotation(trimmed.toStdString())) return;
    m_rotation = trimmed;
    emit rotationChanged();
    scheduleSave();
}

void ConfigService::setKeyboardCommand(const QString &cmd)
{
    const QString trimmed = cmd.trimmed();
    if (m_keyboardCommand == trimmed) return;
    m_keyboardCommand = trimmed;
    emit keyboardCommandChanged();
    scheduleSave();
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

bool ConfigService::isWidgetEnabled(const QString &widgetId) const
{
    return m_widgetState.value(widgetId).toMap().value(QStringLiteral("enabled"), true).toBool();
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
        const QFileInfoList entries = dir.entryInfoList(filters, QDir::Files | QDir::Readable, QDir::Name);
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
    if (files.isEmpty()) {
        setError(QStringLiteral("No wallpapers found in %1 or /usr/share/backgrounds").arg(m_wallpaperDir));
        return;
    }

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
