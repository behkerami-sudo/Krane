#include "ConfigService.h"
#include "CoreUtils.h"

#include <QCoreApplication>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QFontDatabase>
#include <QIcon>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QLoggingCategory>
#include <QProcess>
#include <QSaveFile>
#include <QSet>
#include <QStandardPaths>
#include <algorithm>
#include <cmath>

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
    // Dynamic asymmetric bento grid on 1920x1200 (small 156x156, medium 328x156, tall 156x328, large 328x328, gap 16)
    if (m_widgetState.isEmpty()) {
        m_widgetState.insert(QStringLiteral("clock"), QVariantMap{
            {QStringLiteral("type"), QStringLiteral("clock")},
            {QStringLiteral("enabled"), true},
            {QStringLiteral("size"), QStringLiteral("medium")},
            {QStringLiteral("order"), 0},
            {QStringLiteral("x"), 0.0125},
            {QStringLiteral("y"), 0.021},
        });
        m_widgetState.insert(QStringLiteral("battery"), QVariantMap{
            {QStringLiteral("type"), QStringLiteral("battery")},
            {QStringLiteral("enabled"), true},
            {QStringLiteral("size"), QStringLiteral("small")},
            {QStringLiteral("order"), 1},
            {QStringLiteral("x"), 0.192},
            {QStringLiteral("y"), 0.021},
        });
        m_widgetState.insert(QStringLiteral("weather"), QVariantMap{
            {QStringLiteral("type"), QStringLiteral("weather")},
            {QStringLiteral("enabled"), true},
            {QStringLiteral("size"), QStringLiteral("large")},
            {QStringLiteral("order"), 2},
            {QStringLiteral("x"), 0.0125},
            {QStringLiteral("y"), 0.172},
        });
        m_widgetState.insert(QStringLiteral("calendar"), QVariantMap{
            {QStringLiteral("type"), QStringLiteral("calendar")},
            {QStringLiteral("enabled"), true},
            {QStringLiteral("size"), QStringLiteral("tall")},
            {QStringLiteral("order"), 3},
            {QStringLiteral("x"), 0.192},
            {QStringLiteral("y"), 0.172},
        });
        m_widgetState.insert(QStringLiteral("quick"), QVariantMap{
            {QStringLiteral("type"), QStringLiteral("quick")},
            {QStringLiteral("enabled"), true},
            {QStringLiteral("size"), QStringLiteral("medium")},
            {QStringLiteral("order"), 4},
            {QStringLiteral("x"), 0.0125},
            {QStringLiteral("y"), 0.476},
        });
        m_widgetState.insert(QStringLiteral("sysmon"), QVariantMap{
            {QStringLiteral("type"), QStringLiteral("sysmon")},
            {QStringLiteral("enabled"), true},
            {QStringLiteral("size"), QStringLiteral("small")},
            {QStringLiteral("order"), 5},
            {QStringLiteral("x"), 0.192},
            {QStringLiteral("y"), 0.476},
        });
        m_widgetState.insert(QStringLiteral("media"), QVariantMap{
            {QStringLiteral("type"), QStringLiteral("media")},
            {QStringLiteral("enabled"), true},
            {QStringLiteral("size"), QStringLiteral("medium")},
            {QStringLiteral("order"), 6},
            {QStringLiteral("x"), 0.0125},
            {QStringLiteral("y"), 0.628},
        });
        return;
    }

    // Backfill type/size/order metadata and deduplicate legacy single-instance keys (e.g. clock-2).
    // Multi-instance reference types (quick_cluster, photo_frame, location_access) keep their unique keys.
    static const QSet<QString> multiInstanceTypes = {
        QStringLiteral("quick_cluster"),
        QStringLiteral("photo_frame"),
        QStringLiteral("location_access"),
    };
    QVariantMap deduped;
    QSet<QString> seenTypes;
    QStringList keys = m_widgetState.keys();
    std::sort(keys.begin(), keys.end(), [this](const QString &a, const QString &b) {
        const int oa = m_widgetState.value(a).toMap().value(QStringLiteral("order"), 0).toInt();
        const int ob = m_widgetState.value(b).toMap().value(QStringLiteral("order"), 0).toInt();
        if (oa != ob) return oa < ob;
        return a < b;
    });
    int nextOrder = 0;
    for (const QString &key : keys) {
        QVariantMap entry = m_widgetState.value(key).toMap();
        QString type = entry.value(QStringLiteral("type")).toString().trimmed().toLower();
        if (type.isEmpty()) {
            const int dashIdx = key.indexOf(QLatin1Char('-'));
            type = dashIdx > 0 ? key.left(dashIdx) : key;
        }
        const bool isMulti = multiInstanceTypes.contains(type);
        if (!isMulti && seenTypes.contains(type)) {
            continue; // Prevent duplicate single-instance widgets across upgrades
        }
        seenTypes.insert(type);
        entry.insert(QStringLiteral("type"), type);
        if (!entry.contains(QStringLiteral("size")) ||
            !utils::isValidWidgetSize(entry.value(QStringLiteral("size")).toString().toStdString())) {
            entry.insert(QStringLiteral("size"),
                         type == QStringLiteral("battery")
                             ? QStringLiteral("small")
                             : QStringLiteral("medium"));
        }
        entry.insert(QStringLiteral("order"), nextOrder++);
        deduped.insert(isMulti ? key : type, entry);
    }
    m_widgetState = deduped;
}

QStringList ConfigService::iconSearchDirectories() const
{
    QStringList dirs = QIcon::themeSearchPaths();
    const QString home = QDir::homePath();
    dirs << home + QStringLiteral("/.local/share/icons")
         << home + QStringLiteral("/.icons")
         << QStringLiteral("/usr/local/share/icons")
         << QStringLiteral("/usr/share/icons");

    QStringList unique;
    QSet<QString> seen;
    for (const QString &d : dirs) {
        if (d.isEmpty() || seen.contains(d)) continue;
        seen.insert(d);
        if (QDir(d).exists()) {
            unique.append(d);
        }
    }
    return unique;
}

QStringList ConfigService::availableIconThemes() const
{
    static const QStringList preferredOrder = {
        QStringLiteral("Papirus-Dark"),
        QStringLiteral("Papirus"),
        QStringLiteral("Papirus-Light"),
        QStringLiteral("breeze-dark"),
        QStringLiteral("breeze"),
        QStringLiteral("Adwaita"),
        QStringLiteral("hicolor"),
    };

    QSet<QString> found;
    for (const QString &base : iconSearchDirectories()) {
        QDir dir(base);
        const QStringList subdirs = dir.entryList(QDir::Dirs | QDir::NoDotAndDotDot | QDir::Readable);
        for (const QString &name : subdirs) {
            if (name == QStringLiteral("default") || name == QStringLiteral("locolor")) {
                continue;
            }
            const QString indexPath = base + QLatin1Char('/') + name + QStringLiteral("/index.theme");
            QFile indexFile(indexPath);
            if (!indexFile.exists() || !indexFile.open(QIODevice::ReadOnly | QIODevice::Text)) {
                continue;
            }
            // Parse lightweight index.theme header to skip cursor-only and hidden themes
            const QString content = QString::fromUtf8(indexFile.read(4096));
            if (content.contains(QStringLiteral("Hidden=true"), Qt::CaseInsensitive)) {
                continue;
            }
            if (!content.contains(QStringLiteral("Directories="), Qt::CaseInsensitive)) {
                continue;
            }
            found.insert(name);
        }
    }

    QStringList ordered;
    for (const QString &pref : preferredOrder) {
        if (found.remove(pref)) {
            ordered.append(pref);
        }
    }

    QStringList remaining = found.values();
    std::sort(remaining.begin(), remaining.end(), [](const QString &a, const QString &b) {
        return a.compare(b, Qt::CaseInsensitive) < 0;
    });
    ordered.append(remaining);

    if (ordered.isEmpty()) {
        ordered.append(QStringLiteral("hicolor"));
    }
    return ordered;
}

QString ConfigService::resolveEffectiveIconTheme() const
{
    const QStringList installed = availableIconThemes();
    if (!m_iconTheme.isEmpty() && installed.contains(m_iconTheme)) {
        return m_iconTheme;
    }
    static const QStringList fallbacks = {
        QStringLiteral("Papirus-Dark"),
        QStringLiteral("Papirus"),
        QStringLiteral("Papirus-Light"),
        QStringLiteral("breeze-dark"),
        QStringLiteral("Adwaita"),
        QStringLiteral("hicolor"),
    };
    for (const QString &fb : fallbacks) {
        if (installed.contains(fb)) {
            return fb;
        }
    }
    return installed.isEmpty() ? QStringLiteral("hicolor") : installed.first();
}

QStringList ConfigService::availableFontFamilies() const
{
    const QStringList all = QFontDatabase::families();
    static const QStringList preferred = {
        QStringLiteral("Noto Sans"),
        QStringLiteral("Inter"),
        QStringLiteral("Liberation Sans"),
        QStringLiteral("DejaVu Sans"),
        QStringLiteral("Cantarell"),
        QStringLiteral("Ubuntu"),
        QStringLiteral("Roboto"),
        QStringLiteral("Adwaita Sans"),
    };

    QStringList out;
    QSet<QString> seen;
    for (const QString &p : preferred) {
        if (all.contains(p) && !seen.contains(p)) {
            out.append(p);
            seen.insert(p);
        }
    }
    for (const QString &fam : all) {
        if (fam.isEmpty() || fam.startsWith(QLatin1Char('.')) || seen.contains(fam)) {
            continue;
        }
        seen.insert(fam);
        out.append(fam);
    }
    if (out.isEmpty()) {
        out.append(QStringLiteral("Noto Sans"));
    }
    return out;
}

void ConfigService::bumpIconThemeRevision()
{
    m_iconThemeRevision += 1;
    emit iconThemeRevisionChanged();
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

    // Snapshot previous values to emit only changed signals
    const QStringList oldPinned = m_pinnedApps;
    const bool oldLabels = m_showWindowLabels;
    const bool old24 = m_use24HourClock;
    const bool oldDnd = m_doNotDisturb;
    const QString oldAccent = m_accentColor;

    const QString oldColorMode = m_colorMode;
    const QString oldFontFam = m_fontFamily;
    const int oldFontSize = m_fontSize;
    const double oldFontScale = m_fontScale;
    const QString oldIconTheme = m_iconTheme;

    const QString oldPanelVis = m_panelVisibility;
    const QString oldPanelPos = m_panelPosition;
    const int oldPanelH = m_panelHeight;
    const int oldPanelIcon = m_panelIconSize;
    const double oldPanelOp = m_panelOpacity;
    const int oldPanelW = m_panelWidthPercent;
    const bool oldPanelFloat = m_panelFloating;
    const int oldPanelHM = m_panelHorizontalMargin;
    const int oldPanelBM = m_panelBottomMargin;
    const int oldPanelRadius = m_panelCornerRadius;
    const bool oldPanelRun = m_panelShowRunningApps;
    const bool oldPanelPin = m_panelShowPinnedApps;
    const bool oldPanelClock = m_panelShowClock;
    const bool oldPanelLaunch = m_panelShowLauncher;
    const bool oldPanelTray = m_panelShowTray;
    const QString oldPanelAlign = m_panelIconAlignment;
    const bool oldPanelInd = m_panelShowActiveIndicator;

    const int oldWinBarH = m_windowTitleBarHeight;
    const int oldWinCtrlSz = m_windowControlSize;
    const bool oldWinRound = m_windowRoundedCorners;
    const bool oldWinRedHover = m_windowCloseRedHover;

    const QString oldWpPath = m_wallpaperPath;
    const QString oldWpFit = m_wallpaperFit;
    const QString oldWpDir = m_wallpaperDir;
    const int oldSlide = m_slideshowSeconds;
    const bool oldShowW = m_showWidgets;
    const QVariantMap oldWidgets = m_widgetState;

    const bool oldTouch = m_touchMode;
    const bool oldAnim = m_animationsEnabled;
    const QString oldAmbient = m_ambientAnimations;
    const QString oldAnimInt = m_animationIntensity;
    const double oldAnimSpeed = m_animationSpeed;
    const bool oldReduceMotion = m_reduceMotion;
    const bool oldAutoRot = m_autoRotate;
    const QString oldRot = m_rotation;
    const QString oldKbd = m_keyboardCommand;
    const QString oldWCity = m_weatherCity;
    const QString oldWCountry = m_weatherCountry;
    const double oldWLat = m_weatherLatitude;
    const double oldWLon = m_weatherLongitude;
    const QString oldWUnit = m_weatherUnit;
    const int oldWRefresh = m_weatherRefreshMinutes;
    const bool oldWHighLow = m_weatherShowHighLow;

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

    m_showWindowLabels = root.value(QStringLiteral("showWindowLabels")).toBool(m_showWindowLabels);
    m_use24HourClock = root.value(QStringLiteral("use24HourClock")).toBool(m_use24HourClock);
    m_doNotDisturb = root.value(QStringLiteral("doNotDisturb")).toBool(m_doNotDisturb);

    if (root.contains(QStringLiteral("accentColor"))) {
        const QString color = root.value(QStringLiteral("accentColor")).toString(m_accentColor).trimmed();
        if (utils::isValidHexColor(color.toStdString())) {
            m_accentColor = color;
        }
    }

    // Appearance
    if (root.contains(QStringLiteral("colorMode"))) {
        const QString mode = root.value(QStringLiteral("colorMode")).toString(m_colorMode).trimmed().toLower();
        if (utils::isValidColorMode(mode.toStdString())) {
            m_colorMode = mode;
        }
    }
    if (root.contains(QStringLiteral("fontFamily"))) {
        const QString fam = root.value(QStringLiteral("fontFamily")).toString(m_fontFamily).trimmed();
        if (!fam.isEmpty()) m_fontFamily = fam;
    }
    m_fontSize = utils::clampFontSize(root.value(QStringLiteral("fontSize")).toInt(m_fontSize));
    m_fontScale = utils::clampFontScale(root.value(QStringLiteral("fontScale")).toDouble(m_fontScale));
    if (root.contains(QStringLiteral("iconTheme"))) {
        m_iconTheme = root.value(QStringLiteral("iconTheme")).toString(m_iconTheme).trimmed();
    }

    // Panel / taskbar
    if (root.contains(QStringLiteral("panelVisibility"))) {
        const QString vis = root.value(QStringLiteral("panelVisibility")).toString(m_panelVisibility).trimmed().toLower();
        if (utils::isValidPanelVisibility(vis.toStdString())) {
            m_panelVisibility = vis;
        }
    }
    if (root.contains(QStringLiteral("panelPosition"))) {
        const QString pos = root.value(QStringLiteral("panelPosition")).toString(m_panelPosition).trimmed().toLower();
        if (utils::isValidPanelPosition(pos.toStdString())) {
            m_panelPosition = pos;
        }
    }
    m_panelHeight = utils::clampPanelHeight(root.value(QStringLiteral("panelHeight")).toInt(m_panelHeight));
    m_panelIconSize = utils::clampPanelIconSize(root.value(QStringLiteral("panelIconSize")).toInt(m_panelIconSize));
    m_panelOpacity = utils::clampPanelOpacity(root.value(QStringLiteral("panelOpacity")).toDouble(m_panelOpacity));
    m_panelWidthPercent = utils::clampPanelWidthPercent(root.value(QStringLiteral("panelWidthPercent")).toInt(m_panelWidthPercent));
    m_panelFloating = root.value(QStringLiteral("panelFloating")).toBool(m_panelFloating);
    m_panelHorizontalMargin = utils::clampPanelMargin(root.value(QStringLiteral("panelHorizontalMargin")).toInt(m_panelHorizontalMargin));
    m_panelBottomMargin = utils::clampPanelMargin(root.value(QStringLiteral("panelBottomMargin")).toInt(m_panelBottomMargin));
    m_panelCornerRadius = utils::clampCornerRadius(root.value(QStringLiteral("panelCornerRadius")).toInt(m_panelCornerRadius));
    m_panelShowRunningApps = root.value(QStringLiteral("panelShowRunningApps")).toBool(m_panelShowRunningApps);
    m_panelShowPinnedApps = root.value(QStringLiteral("panelShowPinnedApps")).toBool(m_panelShowPinnedApps);
    m_panelShowClock = root.value(QStringLiteral("panelShowClock")).toBool(m_panelShowClock);
    m_panelShowLauncher = root.value(QStringLiteral("panelShowLauncher")).toBool(m_panelShowLauncher);
    m_panelShowTray = root.value(QStringLiteral("panelShowTray")).toBool(m_panelShowTray);
    if (root.contains(QStringLiteral("panelIconAlignment"))) {
        const QString align = root.value(QStringLiteral("panelIconAlignment")).toString(m_panelIconAlignment).trimmed().toLower();
        if (utils::isValidPanelAlignment(align.toStdString())) {
            m_panelIconAlignment = align;
        }
    }
    m_panelShowActiveIndicator = root.value(QStringLiteral("panelShowActiveIndicator")).toBool(m_panelShowActiveIndicator);

    // Window controls & title bar
    m_windowTitleBarHeight = utils::clampWindowTitleBarHeight(root.value(QStringLiteral("windowTitleBarHeight")).toInt(m_windowTitleBarHeight));
    m_windowControlSize = utils::clampWindowControlSize(root.value(QStringLiteral("windowControlSize")).toInt(m_windowControlSize));
    m_windowRoundedCorners = root.value(QStringLiteral("windowRoundedCorners")).toBool(m_windowRoundedCorners);
    m_windowCloseRedHover = root.value(QStringLiteral("windowCloseRedHover")).toBool(m_windowCloseRedHover);

    // Wallpaper & widgets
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

    // Tablet, display & motion
    m_touchMode = root.value(QStringLiteral("touchMode")).toBool(m_touchMode);
    m_animationsEnabled = root.value(QStringLiteral("animationsEnabled")).toBool(m_animationsEnabled);
    if (root.contains(QStringLiteral("ambientAnimations"))) {
        const QString amb = root.value(QStringLiteral("ambientAnimations")).toString(m_ambientAnimations).trimmed().toLower();
        if (utils::isValidAmbientMode(amb.toStdString())) {
            m_ambientAnimations = amb;
        }
    }
    if (root.contains(QStringLiteral("animationIntensity"))) {
        const QString intensity = root.value(QStringLiteral("animationIntensity")).toString(m_animationIntensity).trimmed().toLower();
        if (utils::isValidAnimationIntensity(intensity.toStdString())) {
            m_animationIntensity = intensity;
        }
    }
    m_animationSpeed = utils::clampAnimationSpeed(root.value(QStringLiteral("animationSpeed")).toDouble(m_animationSpeed));
    m_reduceMotion = root.value(QStringLiteral("reduceMotion")).toBool(m_reduceMotion);
    m_autoRotate = root.value(QStringLiteral("autoRotate")).toBool(m_autoRotate);

    const QString rot = root.value(QStringLiteral("rotation")).toString(m_rotation).trimmed();
    if (utils::isValidRotation(rot.toStdString())) {
        m_rotation = rot;
    }
    m_keyboardCommand = root.value(QStringLiteral("keyboardCommand")).toString(m_keyboardCommand).trimmed();

    // Weather
    if (root.contains(QStringLiteral("weatherCity"))) {
        m_weatherCity = root.value(QStringLiteral("weatherCity")).toString(m_weatherCity).trimmed();
    }
    if (root.contains(QStringLiteral("weatherCountry"))) {
        m_weatherCountry = root.value(QStringLiteral("weatherCountry")).toString(m_weatherCountry).trimmed();
    }
    const double wLat = root.value(QStringLiteral("weatherLatitude")).toDouble(m_weatherLatitude);
    const double wLon = root.value(QStringLiteral("weatherLongitude")).toDouble(m_weatherLongitude);
    if (utils::isValidLatitude(wLat) && utils::isValidLongitude(wLon)) {
        m_weatherLatitude = wLat;
        m_weatherLongitude = wLon;
    }
    if (root.contains(QStringLiteral("weatherUnit"))) {
        const QString u = root.value(QStringLiteral("weatherUnit")).toString(m_weatherUnit).trimmed().toUpper();
        if (utils::isValidWeatherUnit(u.toStdString())) {
            m_weatherUnit = u;
        }
    }
    m_weatherRefreshMinutes = utils::clampWeatherRefreshMinutes(
        root.value(QStringLiteral("weatherRefreshMinutes")).toInt(m_weatherRefreshMinutes));
    m_weatherShowHighLow = root.value(QStringLiteral("weatherShowHighLow")).toBool(m_weatherShowHighLow);

    if (root.contains(QStringLiteral("widgets")) && root.value(QStringLiteral("widgets")).isObject()) {
        m_widgetState.clear();
        const QJsonObject widgets = root.value(QStringLiteral("widgets")).toObject();
        for (auto it = widgets.begin(); it != widgets.end(); ++it) {
            if (it.value().isObject()) {
                QVariantMap entry = it.value().toObject().toVariantMap();
                entry.insert(QStringLiteral("x"), qBound(0.0, entry.value(QStringLiteral("x"), 0.0125).toDouble(), 0.92));
                entry.insert(QStringLiteral("y"), qBound(0.0, entry.value(QStringLiteral("y"), 0.020).toDouble(), 0.88));
                m_widgetState.insert(it.key(), entry);
            }
        }
    }

    ensureDefaultWidgets();
    updateSlideshowTimer();
    m_dirty = false;

    if (m_pinnedApps != oldPinned) emit pinnedAppsChanged();
    if (m_showWindowLabels != oldLabels) emit showWindowLabelsChanged();
    if (m_use24HourClock != old24) emit use24HourClockChanged();
    if (m_doNotDisturb != oldDnd) emit doNotDisturbChanged();
    if (m_accentColor != oldAccent) emit accentColorChanged();

    if (m_colorMode != oldColorMode) emit colorModeChanged();
    if (m_fontFamily != oldFontFam) emit fontFamilyChanged();
    if (m_fontSize != oldFontSize) emit fontSizeChanged();
    if (std::abs(m_fontScale - oldFontScale) > 1e-6) emit fontScaleChanged();
    if (m_iconTheme != oldIconTheme) emit iconThemeChanged();

    if (m_panelVisibility != oldPanelVis) emit panelVisibilityChanged();
    if (m_panelPosition != oldPanelPos) emit panelPositionChanged();
    if (m_panelHeight != oldPanelH) emit panelHeightChanged();
    if (m_panelIconSize != oldPanelIcon) emit panelIconSizeChanged();
    if (std::abs(m_panelOpacity - oldPanelOp) > 1e-6) emit panelOpacityChanged();
    if (m_panelWidthPercent != oldPanelW) emit panelWidthPercentChanged();
    if (m_panelFloating != oldPanelFloat) emit panelFloatingChanged();
    if (m_panelHorizontalMargin != oldPanelHM) emit panelHorizontalMarginChanged();
    if (m_panelBottomMargin != oldPanelBM) emit panelBottomMarginChanged();
    if (m_panelCornerRadius != oldPanelRadius) emit panelCornerRadiusChanged();
    if (m_panelShowRunningApps != oldPanelRun) emit panelShowRunningAppsChanged();
    if (m_panelShowPinnedApps != oldPanelPin) emit panelShowPinnedAppsChanged();
    if (m_panelShowClock != oldPanelClock) emit panelShowClockChanged();
    if (m_panelShowLauncher != oldPanelLaunch) emit panelShowLauncherChanged();
    if (m_panelShowTray != oldPanelTray) emit panelShowTrayChanged();
    if (m_panelIconAlignment != oldPanelAlign) emit panelIconAlignmentChanged();
    if (m_panelShowActiveIndicator != oldPanelInd) emit panelShowActiveIndicatorChanged();

    if (m_windowTitleBarHeight != oldWinBarH) emit windowTitleBarHeightChanged();
    if (m_windowControlSize != oldWinCtrlSz) emit windowControlSizeChanged();
    if (m_windowRoundedCorners != oldWinRound) emit windowRoundedCornersChanged();
    if (m_windowCloseRedHover != oldWinRedHover) emit windowCloseRedHoverChanged();

    if (m_wallpaperPath != oldWpPath) emit wallpaperPathChanged();
    if (m_wallpaperFit != oldWpFit) emit wallpaperFitChanged();
    if (m_wallpaperDir != oldWpDir) emit wallpaperDirChanged();
    if (m_slideshowSeconds != oldSlide) emit slideshowSecondsChanged();
    if (m_showWidgets != oldShowW) emit showWidgetsChanged();
    if (m_widgetState != oldWidgets) {
        emit widgetStateChanged();
        emit widgetListChanged();
    }

    if (m_touchMode != oldTouch) emit touchModeChanged();
    if (m_animationsEnabled != oldAnim) emit animationsEnabledChanged();
    if (m_ambientAnimations != oldAmbient) emit ambientAnimationsChanged();
    if (m_animationIntensity != oldAnimInt) emit animationIntensityChanged();
    if (std::abs(m_animationSpeed - oldAnimSpeed) > 1e-6) emit animationSpeedChanged();
    if (m_reduceMotion != oldReduceMotion) emit reduceMotionChanged();
    if (m_autoRotate != oldAutoRot) emit autoRotateChanged();
    if (m_rotation != oldRot) emit rotationChanged();
    if (m_keyboardCommand != oldKbd) emit keyboardCommandChanged();

    if (m_weatherCity != oldWCity || m_weatherCountry != oldWCountry ||
        std::abs(m_weatherLatitude - oldWLat) > 1e-6 || std::abs(m_weatherLongitude - oldWLon) > 1e-6) {
        emit weatherLocationChanged();
    }
    if (m_weatherUnit != oldWUnit) emit weatherUnitChanged();
    if (m_weatherRefreshMinutes != oldWRefresh) emit weatherRefreshMinutesChanged();
    if (m_weatherShowHighLow != oldWHighLow) emit weatherShowHighLowChanged();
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
    root.insert(QStringLiteral("showWindowLabels"), m_showWindowLabels);
    root.insert(QStringLiteral("use24HourClock"), m_use24HourClock);
    root.insert(QStringLiteral("doNotDisturb"), m_doNotDisturb);
    root.insert(QStringLiteral("accentColor"), m_accentColor);

    // Appearance
    root.insert(QStringLiteral("colorMode"), m_colorMode);
    root.insert(QStringLiteral("fontFamily"), m_fontFamily);
    root.insert(QStringLiteral("fontSize"), m_fontSize);
    root.insert(QStringLiteral("fontScale"), m_fontScale);
    root.insert(QStringLiteral("iconTheme"), m_iconTheme);

    // Panel / taskbar
    root.insert(QStringLiteral("panelVisibility"), m_panelVisibility);
    root.insert(QStringLiteral("panelPosition"), m_panelPosition);
    root.insert(QStringLiteral("panelHeight"), m_panelHeight);
    root.insert(QStringLiteral("panelIconSize"), m_panelIconSize);
    root.insert(QStringLiteral("panelOpacity"), m_panelOpacity);
    root.insert(QStringLiteral("panelWidthPercent"), m_panelWidthPercent);
    root.insert(QStringLiteral("panelFloating"), m_panelFloating);
    root.insert(QStringLiteral("panelHorizontalMargin"), m_panelHorizontalMargin);
    root.insert(QStringLiteral("panelBottomMargin"), m_panelBottomMargin);
    root.insert(QStringLiteral("panelCornerRadius"), m_panelCornerRadius);
    root.insert(QStringLiteral("panelShowRunningApps"), m_panelShowRunningApps);
    root.insert(QStringLiteral("panelShowPinnedApps"), m_panelShowPinnedApps);
    root.insert(QStringLiteral("panelShowClock"), m_panelShowClock);
    root.insert(QStringLiteral("panelShowLauncher"), m_panelShowLauncher);
    root.insert(QStringLiteral("panelShowTray"), m_panelShowTray);
    root.insert(QStringLiteral("panelIconAlignment"), m_panelIconAlignment);
    root.insert(QStringLiteral("panelShowActiveIndicator"), m_panelShowActiveIndicator);

    // Window controls & title bar
    root.insert(QStringLiteral("windowTitleBarHeight"), m_windowTitleBarHeight);
    root.insert(QStringLiteral("windowControlSize"), m_windowControlSize);
    root.insert(QStringLiteral("windowRoundedCorners"), m_windowRoundedCorners);
    root.insert(QStringLiteral("windowCloseRedHover"), m_windowCloseRedHover);

    // Wallpaper & widgets
    root.insert(QStringLiteral("wallpaperPath"), m_wallpaperPath);
    root.insert(QStringLiteral("wallpaperFit"), m_wallpaperFit);
    root.insert(QStringLiteral("wallpaperDir"), m_wallpaperDir);
    root.insert(QStringLiteral("slideshowSeconds"), m_slideshowSeconds);
    root.insert(QStringLiteral("showWidgets"), m_showWidgets);

    // Tablet, display & motion
    root.insert(QStringLiteral("touchMode"), m_touchMode);
    root.insert(QStringLiteral("animationsEnabled"), m_animationsEnabled);
    root.insert(QStringLiteral("ambientAnimations"), m_ambientAnimations);
    root.insert(QStringLiteral("animationIntensity"), m_animationIntensity);
    root.insert(QStringLiteral("animationSpeed"), m_animationSpeed);
    root.insert(QStringLiteral("reduceMotion"), m_reduceMotion);
    root.insert(QStringLiteral("autoRotate"), m_autoRotate);
    root.insert(QStringLiteral("rotation"), m_rotation);
    root.insert(QStringLiteral("keyboardCommand"), m_keyboardCommand);

    // Weather
    root.insert(QStringLiteral("weatherCity"), m_weatherCity);
    root.insert(QStringLiteral("weatherCountry"), m_weatherCountry);
    root.insert(QStringLiteral("weatherLatitude"), m_weatherLatitude);
    root.insert(QStringLiteral("weatherLongitude"), m_weatherLongitude);
    root.insert(QStringLiteral("weatherUnit"), m_weatherUnit);
    root.insert(QStringLiteral("weatherRefreshMinutes"), m_weatherRefreshMinutes);
    root.insert(QStringLiteral("weatherShowHighLow"), m_weatherShowHighLow);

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

// Appearance setters
void ConfigService::setColorMode(const QString &mode)
{
    const QString norm = mode.trimmed().toLower();
    if (m_colorMode == norm || !utils::isValidColorMode(norm.toStdString())) return;
    m_colorMode = norm;
    emit colorModeChanged();
    scheduleSave();
}

void ConfigService::setFontFamily(const QString &family)
{
    const QString trimmed = family.trimmed();
    if (trimmed.isEmpty() || m_fontFamily == trimmed) return;
    m_fontFamily = trimmed;
    emit fontFamilyChanged();
    scheduleSave();
}

void ConfigService::setFontSize(int size)
{
    size = utils::clampFontSize(size);
    if (m_fontSize == size) return;
    m_fontSize = size;
    emit fontSizeChanged();
    scheduleSave();
}

void ConfigService::setFontScale(double scale)
{
    scale = std::round(utils::clampFontScale(scale) * 100.0) / 100.0;
    if (std::abs(m_fontScale - scale) < 1e-6) return;
    m_fontScale = scale;
    emit fontScaleChanged();
    scheduleSave();
}

void ConfigService::setIconTheme(const QString &theme)
{
    const QString trimmed = theme.trimmed();
    if (m_iconTheme == trimmed) return;
    m_iconTheme = trimmed;
    emit iconThemeChanged();
    scheduleSave();
}

// Bottom panel setters
void ConfigService::setPanelVisibility(const QString &mode)
{
    const QString trimmed = mode.trimmed().toLower();
    if (m_panelVisibility == trimmed || !utils::isValidPanelVisibility(trimmed.toStdString())) return;
    m_panelVisibility = trimmed;
    emit panelVisibilityChanged();
    scheduleSave();
}

void ConfigService::setPanelPosition(const QString &pos)
{
    const QString trimmed = pos.trimmed().toLower();
    if (m_panelPosition == trimmed || !utils::isValidPanelPosition(trimmed.toStdString())) return;
    m_panelPosition = trimmed;
    emit panelPositionChanged();
    scheduleSave();
}

void ConfigService::setPanelHeight(int height)
{
    height = utils::clampPanelHeight(height);
    if (m_panelHeight == height) return;
    m_panelHeight = height;
    emit panelHeightChanged();
    scheduleSave();
}

void ConfigService::setPanelIconSize(int size)
{
    size = utils::clampPanelIconSize(size);
    if (m_panelIconSize == size) return;
    m_panelIconSize = size;
    emit panelIconSizeChanged();
    scheduleSave();
}

void ConfigService::setPanelOpacity(double opacity)
{
    opacity = std::round(utils::clampPanelOpacity(opacity) * 100.0) / 100.0;
    if (std::abs(m_panelOpacity - opacity) < 1e-6) return;
    m_panelOpacity = opacity;
    emit panelOpacityChanged();
    scheduleSave();
}

void ConfigService::setPanelWidthPercent(int pct)
{
    pct = utils::clampPanelWidthPercent(pct);
    if (m_panelWidthPercent == pct) return;
    m_panelWidthPercent = pct;
    emit panelWidthPercentChanged();
    scheduleSave();
}

void ConfigService::setPanelFloating(bool floating)
{
    if (m_panelFloating == floating) return;
    m_panelFloating = floating;
    emit panelFloatingChanged();
    scheduleSave();
}

void ConfigService::setPanelHorizontalMargin(int margin)
{
    margin = utils::clampPanelMargin(margin);
    if (m_panelHorizontalMargin == margin) return;
    m_panelHorizontalMargin = margin;
    emit panelHorizontalMarginChanged();
    scheduleSave();
}

void ConfigService::setPanelBottomMargin(int margin)
{
    margin = utils::clampPanelMargin(margin);
    if (m_panelBottomMargin == margin) return;
    m_panelBottomMargin = margin;
    emit panelBottomMarginChanged();
    scheduleSave();
}

void ConfigService::setPanelCornerRadius(int radius)
{
    radius = utils::clampCornerRadius(radius);
    if (m_panelCornerRadius == radius) return;
    m_panelCornerRadius = radius;
    emit panelCornerRadiusChanged();
    scheduleSave();
}

void ConfigService::setPanelShowRunningApps(bool show)
{
    if (m_panelShowRunningApps == show) return;
    m_panelShowRunningApps = show;
    emit panelShowRunningAppsChanged();
    scheduleSave();
}

void ConfigService::setPanelShowPinnedApps(bool show)
{
    if (m_panelShowPinnedApps == show) return;
    m_panelShowPinnedApps = show;
    emit panelShowPinnedAppsChanged();
    scheduleSave();
}

void ConfigService::setPanelShowClock(bool show)
{
    if (m_panelShowClock == show) return;
    m_panelShowClock = show;
    emit panelShowClockChanged();
    scheduleSave();
}

void ConfigService::setPanelShowLauncher(bool show)
{
    if (m_panelShowLauncher == show) return;
    m_panelShowLauncher = show;
    emit panelShowLauncherChanged();
    scheduleSave();
}

void ConfigService::setPanelShowTray(bool show)
{
    if (m_panelShowTray == show) return;
    m_panelShowTray = show;
    emit panelShowTrayChanged();
    scheduleSave();
}

void ConfigService::setPanelIconAlignment(const QString &alignment)
{
    const QString trimmed = alignment.trimmed().toLower();
    if (m_panelIconAlignment == trimmed || !utils::isValidPanelAlignment(trimmed.toStdString())) return;
    m_panelIconAlignment = trimmed;
    emit panelIconAlignmentChanged();
    scheduleSave();
}

void ConfigService::setPanelShowActiveIndicator(bool show)
{
    if (m_panelShowActiveIndicator == show) return;
    m_panelShowActiveIndicator = show;
    emit panelShowActiveIndicatorChanged();
    scheduleSave();
}

// Window control & title bar setters
void ConfigService::setWindowTitleBarHeight(int px)
{
    px = utils::clampWindowTitleBarHeight(px);
    if (m_windowTitleBarHeight == px) return;
    m_windowTitleBarHeight = px;
    emit windowTitleBarHeightChanged();
    scheduleSave();
}

void ConfigService::setWindowControlSize(int px)
{
    px = utils::clampWindowControlSize(px);
    if (m_windowControlSize == px) return;
    m_windowControlSize = px;
    emit windowControlSizeChanged();
    scheduleSave();
}

void ConfigService::setWindowRoundedCorners(bool enabled)
{
    if (m_windowRoundedCorners == enabled) return;
    m_windowRoundedCorners = enabled;
    emit windowRoundedCornersChanged();
    scheduleSave();
}

void ConfigService::setWindowCloseRedHover(bool enabled)
{
    if (m_windowCloseRedHover == enabled) return;
    m_windowCloseRedHover = enabled;
    emit windowCloseRedHoverChanged();
    scheduleSave();
}

// Wallpaper & widgets setters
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

// Tablet, display & motion setters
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

void ConfigService::setAmbientAnimations(const QString &mode)
{
    const QString norm = mode.trimmed().toLower();
    if (m_ambientAnimations == norm || !utils::isValidAmbientMode(norm.toStdString())) return;
    m_ambientAnimations = norm;
    emit ambientAnimationsChanged();
    scheduleSave();
}

void ConfigService::setAnimationIntensity(const QString &intensity)
{
    const QString trimmed = intensity.trimmed().toLower();
    if (m_animationIntensity == trimmed || !utils::isValidAnimationIntensity(trimmed.toStdString())) return;
    m_animationIntensity = trimmed;
    emit animationIntensityChanged();
    scheduleSave();
}

void ConfigService::setAnimationSpeed(double speed)
{
    speed = std::round(utils::clampAnimationSpeed(speed) * 100.0) / 100.0;
    if (std::abs(m_animationSpeed - speed) < 1e-6) return;
    m_animationSpeed = speed;
    emit animationSpeedChanged();
    scheduleSave();
}

void ConfigService::setReduceMotion(bool reduce)
{
    if (m_reduceMotion == reduce) return;
    m_reduceMotion = reduce;
    emit reduceMotionChanged();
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

void ConfigService::setWeatherUnit(const QString &unit)
{
    const QString upper = unit.trimmed().toUpper();
    if (m_weatherUnit == upper || !utils::isValidWeatherUnit(upper.toStdString())) return;
    m_weatherUnit = upper;
    emit weatherUnitChanged();
    scheduleSave();
}

void ConfigService::setWeatherRefreshMinutes(int minutes)
{
    minutes = utils::clampWeatherRefreshMinutes(minutes);
    if (m_weatherRefreshMinutes == minutes) return;
    m_weatherRefreshMinutes = minutes;
    emit weatherRefreshMinutesChanged();
    scheduleSave();
}

void ConfigService::setWeatherShowHighLow(bool show)
{
    if (m_weatherShowHighLow == show) return;
    m_weatherShowHighLow = show;
    emit weatherShowHighLowChanged();
    scheduleSave();
}

void ConfigService::setWeatherLocation(const QString &city, const QString &country, double lat, double lon)
{
    const QString cleanCity = city.trimmed();
    const QString cleanCountry = country.trimmed();
    if (cleanCity.isEmpty() || !utils::isValidLatitude(lat) || !utils::isValidLongitude(lon)) {
        setError(QStringLiteral("Invalid weather location coordinates."));
        return;
    }
    if (m_weatherCity == cleanCity && m_weatherCountry == cleanCountry &&
        std::abs(m_weatherLatitude - lat) < 1e-6 && std::abs(m_weatherLongitude - lon) < 1e-6) {
        return;
    }
    m_weatherCity = cleanCity;
    m_weatherCountry = cleanCountry;
    m_weatherLatitude = lat;
    m_weatherLongitude = lon;
    emit weatherLocationChanged();
    scheduleSave();
}

void ConfigService::clearWeatherLocation()
{
    if (m_weatherCity.isEmpty() && m_weatherCountry.isEmpty() &&
        std::abs(m_weatherLatitude) < 1e-6 && std::abs(m_weatherLongitude) < 1e-6) {
        return;
    }
    m_weatherCity.clear();
    m_weatherCountry.clear();
    m_weatherLatitude = 0.0;
    m_weatherLongitude = 0.0;
    emit weatherLocationChanged();
    scheduleSave();
}

void ConfigService::resetAppearanceDefaults()
{
    setColorMode(QStringLiteral("light"));
    setFontFamily(QStringLiteral("Noto Sans"));
    setFontSize(15);
    setFontScale(1.0);
    setAccentColor(QStringLiteral("#D32F2F"));
    setIconTheme(QString());
}

void ConfigService::resetPanelDefaults()
{
    setPanelVisibility(QStringLiteral("always"));
    setPanelPosition(QStringLiteral("bottom"));
    setPanelHeight(66);
    setPanelIconSize(28);
    setPanelOpacity(0.96);
    setPanelWidthPercent(94);
    setPanelFloating(true);
    setPanelHorizontalMargin(18);
    setPanelBottomMargin(10);
    setPanelCornerRadius(22);
    setPanelShowRunningApps(true);
    setPanelShowPinnedApps(true);
    setPanelShowClock(true);
    setPanelShowLauncher(true);
    setPanelShowTray(true);
    setPanelIconAlignment(QStringLiteral("center"));
    setPanelShowActiveIndicator(true);
    setShowWindowLabels(true);
}

void ConfigService::resetWindowDefaults()
{
    setWindowTitleBarHeight(46);
    setWindowControlSize(44);
    setWindowRoundedCorners(true);
    setWindowCloseRedHover(true);
}

bool ConfigService::applySystemTheme(const QString &mode)
{
    const QString targetMode = mode.trimmed().toLower().isEmpty() ? m_colorMode : mode.trimmed().toLower();
    if (!utils::isValidColorMode(targetMode.toStdString())) {
        m_lastSystemThemeStatus = QStringLiteral("Invalid theme mode requested.");
        emit systemThemeStatusChanged();
        return false;
    }

    const QString appDir = QCoreApplication::applicationDirPath();
    const QStringList candidates = {
        QStringLiteral("/usr/share/krane-next/apply-krane-theme.sh"),
        appDir + QStringLiteral("/../config/apply-krane-theme.sh"),
        appDir + QStringLiteral("/../../config/apply-krane-theme.sh"),
    };

    QString scriptPath;
    for (const QString &c : candidates) {
        const QFileInfo fi(c);
        if (fi.exists() && fi.isFile() && fi.isReadable()) {
            scriptPath = fi.canonicalFilePath();
            break;
        }
    }

    if (scriptPath.isEmpty()) {
        m_lastSystemThemeStatus = QStringLiteral("Theme script not found. Reinstall Krane Next or run config/apply-krane-theme.sh.");
        emit systemThemeStatusChanged();
        return false;
    }

    QProcess proc;
    proc.start(QStringLiteral("bash"), QStringList{scriptPath, QStringLiteral("--mode"), targetMode});
    if (!proc.waitForFinished(12000)) {
        proc.kill();
        m_lastSystemThemeStatus = QStringLiteral("Timed out syncing Openbox and LXQt theme.");
        emit systemThemeStatusChanged();
        return false;
    }

    if (proc.exitStatus() != QProcess::NormalExit || proc.exitCode() != 0) {
        const QString err = QString::fromUtf8(proc.readAllStandardError()).trimmed();
        m_lastSystemThemeStatus = err.isEmpty()
            ? QStringLiteral("Theme sync exited with code %1.").arg(proc.exitCode())
            : err.left(200);
        emit systemThemeStatusChanged();
        return false;
    }

    m_lastSystemThemeStatus = QStringLiteral("Synced Openbox, LXQt & Qt (%1) with timestamped backups.").arg(targetMode);
    emit systemThemeStatusChanged();
    return true;
}

void ConfigService::resetAnimationDefaults()
{
    setAnimationsEnabled(true);
    setAmbientAnimations(QStringLiteral("smart"));
    setAnimationIntensity(QStringLiteral("balanced"));
    setAnimationSpeed(1.0);
    setReduceMotion(false);
}

void ConfigService::resetWidgetLayout()
{
    m_widgetState.clear();
    ensureDefaultWidgets();
    emit widgetStateChanged();
    emit widgetListChanged();
    save();
}

void ConfigService::applyReferenceShowcaseLayout()
{
    // Exact 9-column x 6-row layout mirroring the supplied reference sheet.
    // Normalized coordinates target 1920x1200 (~1114px height above floating dock)
    // using 156px standard square/circle tiles, 328x156 wide cards, and 16px gaps.
    m_widgetState.clear();
    int order = 0;
    auto put = [&](const QString &id, const QString &type, const QString &size, int col, int row,
                   QVariantMap extra = {}) {
        const double x0 = 0.089;
        const double dx = 0.090;
        const double y0 = 0.036;
        const double dy = 0.156;
        QVariantMap m = std::move(extra);
        m.insert(QStringLiteral("type"), type);
        m.insert(QStringLiteral("enabled"), true);
        m.insert(QStringLiteral("size"), size);
        m.insert(QStringLiteral("order"), order++);
        m.insert(QStringLiteral("x"), qBound(0.0, x0 + col * dx, 0.90));
        m.insert(QStringLiteral("y"), qBound(0.0, y0 + row * dy, 0.86));
        m_widgetState.insert(id, m);
    };

    // Row 0 (A1-I1)
    put(QStringLiteral("weather_hilo"), QStringLiteral("weather_hilo"), QStringLiteral("small"), 0, 0);
    put(QStringLiteral("cluster_power_data"), QStringLiteral("quick_cluster"), QStringLiteral("small"), 1, 0,
        {{QStringLiteral("preset"), QStringLiteral("power_data")}});
    put(QStringLiteral("steps_streak"), QStringLiteral("steps_streak"), QStringLiteral("small"), 2, 0);
    put(QStringLiteral("screentime_dots"), QStringLiteral("screentime_dots"), QStringLiteral("small"), 3, 0);
    put(QStringLiteral("music_dot"), QStringLiteral("music_dot"), QStringLiteral("small"), 4, 0);
    put(QStringLiteral("coordinates"), QStringLiteral("coordinates"), QStringLiteral("small"), 5, 0);
    put(QStringLiteral("analog_clock_light"), QStringLiteral("analog_clock_light"), QStringLiteral("small"), 6, 0);
    put(QStringLiteral("screentime_overlimit"), QStringLiteral("screentime_overlimit"), QStringLiteral("small"), 7, 0);
    put(QStringLiteral("pair_device"), QStringLiteral("pair_device"), QStringLiteral("small"), 8, 0);

    // Row 1 (A2-I2)
    put(QStringLiteral("cluster_qr_torch"), QStringLiteral("quick_cluster"), QStringLiteral("small"), 0, 1,
        {{QStringLiteral("preset"), QStringLiteral("qr_torch")}});
    put(QStringLiteral("app_limit_counter"), QStringLiteral("app_limit_counter"), QStringLiteral("small"), 1, 1);
    put(QStringLiteral("cluster_media_privacy"), QStringLiteral("quick_cluster"), QStringLiteral("small"), 2, 1,
        {{QStringLiteral("preset"), QStringLiteral("media_privacy")}});
    put(QStringLiteral("weekly_screentime"), QStringLiteral("weekly_screentime"), QStringLiteral("wide"), 3, 1);
    put(QStringLiteral("photo_frame_0"), QStringLiteral("photo_frame"), QStringLiteral("small"), 5, 1,
        {{QStringLiteral("variant"), 0}});
    put(QStringLiteral("auto_rotate_circle"), QStringLiteral("auto_rotate_circle"), QStringLiteral("small"), 6, 1);
    put(QStringLiteral("cluster_capture"), QStringLiteral("quick_cluster"), QStringLiteral("small"), 7, 1,
        {{QStringLiteral("preset"), QStringLiteral("capture")}});
    put(QStringLiteral("photo_frame_1"), QStringLiteral("photo_frame"), QStringLiteral("small"), 8, 1,
        {{QStringLiteral("variant"), 1}});

    // Row 2 (A3-I3)
    put(QStringLiteral("cluster_dim_share"), QStringLiteral("quick_cluster"), QStringLiteral("small"), 0, 2,
        {{QStringLiteral("preset"), QStringLiteral("dim_share")}});
    put(QStringLiteral("voice_recorder"), QStringLiteral("voice_recorder"), QStringLiteral("small"), 1, 2);
    put(QStringLiteral("analog_clock_dark"), QStringLiteral("analog_clock_dark"), QStringLiteral("small"), 2, 2);
    put(QStringLiteral("weather_mini_cluster"), QStringLiteral("weather_mini_cluster"), QStringLiteral("small"), 3, 2);
    put(QStringLiteral("dot_burst"), QStringLiteral("dot_burst"), QStringLiteral("small"), 4, 2);
    put(QStringLiteral("timer_circle"), QStringLiteral("timer_circle"), QStringLiteral("small"), 5, 2);
    put(QStringLiteral("cluster_bt_data"), QStringLiteral("quick_cluster"), QStringLiteral("small"), 6, 2,
        {{QStringLiteral("preset"), QStringLiteral("bt_data")}});
    put(QStringLiteral("aeroplane_circle"), QStringLiteral("aeroplane_circle"), QStringLiteral("small"), 7, 2);
    put(QStringLiteral("cluster_conn_mini"), QStringLiteral("quick_cluster"), QStringLiteral("small"), 8, 2,
        {{QStringLiteral("preset"), QStringLiteral("conn_mini")}});

    // Row 3 (A4-I4)
    put(QStringLiteral("cluster_hotspot_wifi"), QStringLiteral("quick_cluster"), QStringLiteral("small"), 0, 3,
        {{QStringLiteral("preset"), QStringLiteral("hotspot_wifi")}});
    put(QStringLiteral("earbuds_connect"), QStringLiteral("earbuds_connect"), QStringLiteral("small"), 1, 3);
    put(QStringLiteral("photo_frame_2"), QStringLiteral("photo_frame"), QStringLiteral("small"), 2, 3,
        {{QStringLiteral("variant"), 2}});
    put(QStringLiteral("cluster_weather_dark"), QStringLiteral("quick_cluster"), QStringLiteral("small"), 3, 3,
        {{QStringLiteral("preset"), QStringLiteral("weather_dark")}});
    put(QStringLiteral("vertical_dot_clock"), QStringLiteral("vertical_dot_clock"), QStringLiteral("small"), 4, 3);
    put(QStringLiteral("weather_forecast_wide"), QStringLiteral("weather_forecast_wide"), QStringLiteral("wide"), 5, 3);
    put(QStringLiteral("date_serif"), QStringLiteral("date_serif"), QStringLiteral("small"), 7, 3);
    put(QStringLiteral("location_access_red"), QStringLiteral("location_access"), QStringLiteral("small"), 8, 3,
        {{QStringLiteral("blocked"), true}});

    // Row 4 (A5-I5)
    put(QStringLiteral("location_access_white"), QStringLiteral("location_access"), QStringLiteral("small"), 0, 4,
        {{QStringLiteral("blocked"), false}});
    put(QStringLiteral("activity_dot_grid"), QStringLiteral("activity_dot_grid"), QStringLiteral("small"), 1, 4);
    put(QStringLiteral("dot_ring"), QStringLiteral("dot_ring"), QStringLiteral("small"), 2, 4);
    put(QStringLiteral("day_timezone"), QStringLiteral("day_timezone"), QStringLiteral("small"), 3, 4);
    put(QStringLiteral("cluster_night_remote"), QStringLiteral("quick_cluster"), QStringLiteral("small"), 4, 4,
        {{QStringLiteral("preset"), QStringLiteral("night_remote")}});
    put(QStringLiteral("compass"), QStringLiteral("compass"), QStringLiteral("small"), 5, 4);
    put(QStringLiteral("screen_recorder"), QStringLiteral("screen_recorder"), QStringLiteral("small"), 6, 4);
    put(QStringLiteral("cluster_calc_saver"), QStringLiteral("quick_cluster"), QStringLiteral("small"), 7, 4,
        {{QStringLiteral("preset"), QStringLiteral("calc_saver")}});
    put(QStringLiteral("cluster_home_nfc"), QStringLiteral("quick_cluster"), QStringLiteral("small"), 8, 4,
        {{QStringLiteral("preset"), QStringLiteral("home_nfc")}});

    // Row 5 (A6-I6)
    put(QStringLiteral("flight_card"), QStringLiteral("flight_card"), QStringLiteral("wide"), 0, 5);
    put(QStringLiteral("mic_access"), QStringLiteral("mic_access"), QStringLiteral("small"), 2, 5);
    put(QStringLiteral("cluster_share_bedtime"), QStringLiteral("quick_cluster"), QStringLiteral("small"), 3, 5,
        {{QStringLiteral("preset"), QStringLiteral("share_bedtime")}});
    put(QStringLiteral("power_profile"), QStringLiteral("power_profile"), QStringLiteral("small"), 4, 5);
    put(QStringLiteral("dot_mascot"), QStringLiteral("dot_mascot"), QStringLiteral("small"), 5, 5);
    put(QStringLiteral("cluster_sunny_remote"), QStringLiteral("quick_cluster"), QStringLiteral("small"), 6, 5,
        {{QStringLiteral("preset"), QStringLiteral("sunny_remote")}});
    put(QStringLiteral("album_art"), QStringLiteral("album_art"), QStringLiteral("small"), 7, 5);
    put(QStringLiteral("weather_dot_cloud"), QStringLiteral("weather_dot_cloud"), QStringLiteral("small"), 8, 5);

    m_showWidgets = true;
    emit showWidgetsChanged();
    emit widgetStateChanged();
    emit widgetListChanged();
    save();
}

QVariantList ConfigService::widgetCatalog() const
{
    auto item = [](const char *type, const char *name, const char *desc, const char *icon, const char *defSize) {
        return QVariantMap{
            {QStringLiteral("type"), QString::fromLatin1(type)},
            {QStringLiteral("name"), QString::fromLatin1(name)},
            {QStringLiteral("description"), QString::fromLatin1(desc)},
            {QStringLiteral("icon"), QString::fromLatin1(icon)},
            {QStringLiteral("defaultSize"), QString::fromLatin1(defSize)},
        };
    };
    return {
        // Core Krane Next widgets (preserved)
        item("clock", "Clock", "Minimal geometric digital clock & date", "preferences-system-time", "medium"),
        item("weather", "Weather", "Live Open-Meteo forecast with animated SVG icons", "weather-few-clouds", "medium"),
        item("calendar", "Calendar", "Today highlight and compact monthly grid", "office-calendar", "medium"),
        item("battery", "Battery", "Charge percentage, status, and remaining time", "battery-good", "small"),
        item("sysmon", "System Info", "CPU usage, temperature, memory, and uptime", "utilities-system-monitor", "medium"),
        item("quick", "Quick Settings", "Flat toggles for Wi-Fi, Bluetooth, DND, and Rotate", "preferences-system", "medium"),
        item("media", "Now Playing", "MPRIS playback controls and track artwork", "multimedia-player", "medium"),

        // Recreated Reference Suite (Nothing-inspired monochrome & crimson cards)
        item("weather_hilo", "Weather Hi/Lo Circle", "Circular white high/low temperature badge", "weather-clear", "small"),
        item("weather_forecast_wide", "Weather 6-Day Wide", "Wide dark dot-matrix forecast card", "weather-few-clouds", "wide"),
        item("weather_dot_cloud", "Weather Dot Cloud", "White circle with dot-matrix cloud icon", "weather-overcast", "small"),
        item("weather_mini_cluster", "Weather Mini Cluster", "Cloud, Home, red temp & unit toggle circles", "weather-showers", "small"),
        item("analog_clock_light", "Analog Clock (Light)", "White circle dial with ticks & red second hand", "preferences-system-time", "small"),
        item("analog_clock_dark", "Analog Clock (Dark)", "Minimal obsidian dial with red orbiting dot", "preferences-system-time", "small"),
        item("vertical_dot_clock", "Vertical Dot Clock", "Stacked dot-matrix HH/MM pill + Rotate + DND", "preferences-system-time", "small"),
        item("day_timezone", "Day & Timezone", "Dot-matrix weekday and GMT offset card", "office-calendar", "small"),
        item("date_serif", "Date Serif Numeral", "Bold serif day-of-month square card", "office-calendar", "small"),
        item("coordinates", "Coordinates Circle", "Circular lat/lon/altitude location card", "mark-location", "small"),
        item("steps_streak", "Steps & Streak", "Dot-matrix total steps and streak counter", "utilities-system-monitor", "small"),
        item("screentime_dots", "Screen Time Dots", "Dark dot-matrix bar and uptime readout", "utilities-system-monitor", "small"),
        item("screentime_overlimit", "Over Limit (Red)", "Solid crimson over-limit dot-matrix counter", "dialog-warning", "small"),
        item("app_limit_counter", "App Limit Counter", "Dark tile with red up-arrow and minutes", "dialog-warning", "small"),
        item("weekly_screentime", "Weekly Screen Time", "Wide white SUN–SAT 3-dot bar chart", "utilities-system-monitor", "wide"),
        item("activity_dot_grid", "Activity Dot Grid", "Dark dot-matrix metric & stepped dot chart", "utilities-system-monitor", "small"),
        item("music_dot", "Music Dot Card", "Dark Spotify/MPRIS card with dotted note tile", "multimedia-player", "small"),
        item("album_art", "Album Cover Art", "Square full-bleed cover art with badge", "multimedia-player", "small"),
        item("pair_device", "Pair New Device", "Dark dot-matrix Bluetooth pairing tile", "bluetooth-active", "small"),
        item("earbuds_connect", "Earbuds Connect", "White tile with earbuds graphic & CONNECT", "audio-headphones", "small"),
        item("flight_card", "Flight Boarding Card", "Wide dark dot-matrix flight itinerary", "airplane", "wide"),
        item("voice_recorder", "REC Circle", "Solid red circular voice recorder button", "audio-input-microphone", "small"),
        item("timer_circle", "Timer Circle", "White circle stopwatch with red indicator", "preferences-system-time", "small"),
        item("auto_rotate_circle", "Auto Rotate Circle", "Dark circle rotation toggle wired to display", "object-rotate-right", "small"),
        item("compass", "Compass Circle", "Dark dial with red N and dot-matrix arrow", "mark-location", "small"),
        item("screen_recorder", "Screen Recorder", "Dark circle screen recorder toggle", "media-record", "small"),
        item("location_access", "Location Access", "White/red circular location privacy badge", "mark-location", "small"),
        item("mic_access", "Mic Access (Red)", "Red circular muted mic privacy toggle", "audio-input-microphone", "small"),
        item("aeroplane_circle", "Aeroplane Mode", "White circle airplane toggle wired to Wi-Fi", "network-wireless", "small"),
        item("power_profile", "Power Profile Gauge", "Dark BALANCED tile with radial arc dial", "battery-good", "small"),
        item("dot_mascot", "Dot Phone Mascot", "White tile with dotted phone face graphic", "face-smile", "small"),
        item("dot_burst", "Dot Burst Emblem", "Dark square with symmetrical dot burst", "preferences-desktop", "small"),
        item("dot_ring", "Dot Diamond Ring", "Dark circle with hollow dot diamond", "preferences-desktop", "small"),
        item("photo_frame", "Photo Frame", "White rounded frame for custom photo or art", "image-x-generic", "small"),
        item("quick_cluster", "Toggle Pill Cluster", "2x2 Nothing-style circle/pill toggle cluster", "preferences-system", "small"),
    };
}

QVariantList ConfigService::widgetEntries() const
{
    QVariantList list;
    for (auto it = m_widgetState.constBegin(); it != m_widgetState.constEnd(); ++it) {
        QVariantMap entry = it.value().toMap();
        entry.insert(QStringLiteral("id"), it.key());
        if (!entry.contains(QStringLiteral("type"))) {
            const int dashIdx = it.key().indexOf(QLatin1Char('-'));
            entry.insert(QStringLiteral("type"), dashIdx > 0 ? it.key().left(dashIdx) : it.key());
        }
        if (!entry.contains(QStringLiteral("size"))) {
            entry.insert(QStringLiteral("size"), QStringLiteral("medium"));
        }
        if (!entry.contains(QStringLiteral("enabled"))) {
            entry.insert(QStringLiteral("enabled"), true);
        }
        if (!entry.contains(QStringLiteral("order"))) {
            entry.insert(QStringLiteral("order"), 0);
        }
        list.append(entry);
    }
    std::sort(list.begin(), list.end(), [](const QVariant &a, const QVariant &b) {
        const QVariantMap ma = a.toMap();
        const QVariantMap mb = b.toMap();
        const int oa = ma.value(QStringLiteral("order")).toInt();
        const int ob = mb.value(QStringLiteral("order")).toInt();
        if (oa != ob) return oa < ob;
        return ma.value(QStringLiteral("id")).toString() < mb.value(QStringLiteral("id")).toString();
    });
    return list;
}

bool ConfigService::hasWidgetType(const QString &widgetType) const
{
    const QString type = widgetType.trimmed().toLower();
    if (m_widgetState.contains(type)) return true;
    for (auto it = m_widgetState.constBegin(); it != m_widgetState.constEnd(); ++it) {
        if (it.value().toMap().value(QStringLiteral("type")).toString() == type) {
            return true;
        }
    }
    return false;
}

bool ConfigService::addWidget(const QString &widgetType)
{
    const QString type = widgetType.trimmed().toLower();
    QString defaultSize = QStringLiteral("medium");
    bool valid = false;
    for (const QVariant &item : widgetCatalog()) {
        const QVariantMap m = item.toMap();
        if (m.value(QStringLiteral("type")).toString() == type) {
            defaultSize = m.value(QStringLiteral("defaultSize"), QStringLiteral("medium")).toString();
            valid = true;
            break;
        }
    }
    if (!valid) return false;

    // Prevent duplicate widget instances: if already present, re-enable if disabled; otherwise refuse
    if (m_widgetState.contains(type)) {
        QVariantMap existing = m_widgetState.value(type).toMap();
        if (existing.value(QStringLiteral("enabled"), true).toBool()) {
            return false;
        }
        existing.insert(QStringLiteral("enabled"), true);
        m_widgetState.insert(type, existing);
        emit widgetStateChanged();
        emit widgetListChanged();
        save();
        return true;
    }

    int maxOrder = -1;
    for (auto it = m_widgetState.constBegin(); it != m_widgetState.constEnd(); ++it) {
        maxOrder = qMax(maxOrder, it.value().toMap().value(QStringLiteral("order"), 0).toInt());
    }

    const int count = m_widgetState.size();
    const double nx = qBound(0.0125, 0.0125 + ((count % 3) * 0.18), 0.72);
    const double ny = qBound(0.021, 0.021 + (((count / 3) % 4) * 0.152), 0.72);

    m_widgetState.insert(type, QVariantMap{
        {QStringLiteral("type"), type},
        {QStringLiteral("enabled"), true},
        {QStringLiteral("size"), defaultSize},
        {QStringLiteral("order"), maxOrder + 1},
        {QStringLiteral("x"), nx},
        {QStringLiteral("y"), ny},
    });
    emit widgetStateChanged();
    emit widgetListChanged();
    save();
    return true;
}

bool ConfigService::removeWidget(const QString &widgetId)
{
    if (!m_widgetState.contains(widgetId)) return false;
    m_widgetState.remove(widgetId);
    emit widgetStateChanged();
    emit widgetListChanged();
    save();
    return true;
}

void ConfigService::moveWidgetOrder(const QString &widgetId, int delta)
{
    QVariantList entries = widgetEntries();
    int idx = -1;
    for (int i = 0; i < entries.size(); ++i) {
        if (entries.at(i).toMap().value(QStringLiteral("id")).toString() == widgetId) {
            idx = i;
            break;
        }
    }
    if (idx < 0) return;
    const int target = qBound(0, idx + delta, static_cast<int>(entries.size()) - 1);
    if (target == idx) return;

    entries.move(idx, target);
    for (int i = 0; i < entries.size(); ++i) {
        const QString id = entries.at(i).toMap().value(QStringLiteral("id")).toString();
        QVariantMap map = m_widgetState.value(id).toMap();
        map.insert(QStringLiteral("order"), i);
        m_widgetState.insert(id, map);
    }
    emit widgetStateChanged();
    emit widgetListChanged();
    save();
}

void ConfigService::setWidgetPosition(const QString &widgetId, double normX, double normY)
{
    if (!m_widgetState.contains(widgetId)) return; // Never recreate removed widgets
    QVariantMap entry = m_widgetState.value(widgetId).toMap();
    const double clampedX = qBound(0.0, normX, 0.92);
    const double clampedY = qBound(0.0, normY, 0.88);
    entry.insert(QStringLiteral("x"), clampedX);
    entry.insert(QStringLiteral("y"), clampedY);
    m_widgetState.insert(widgetId, entry);
    emit widgetStateChanged();
    emit widgetGeometryChanged(widgetId, clampedX, clampedY,
                               entry.value(QStringLiteral("w"), 0).toInt(),
                               entry.value(QStringLiteral("h"), 0).toInt());
    scheduleSave();
}

void ConfigService::setWidgetSize(const QString &widgetId, int w, int h)
{
    if (!m_widgetState.contains(widgetId)) return; // Never recreate removed widgets
    QVariantMap entry = m_widgetState.value(widgetId).toMap();
    const int clampedW = qBound(148, w, 640);
    const int clampedH = qBound(140, h, 480);
    entry.insert(QStringLiteral("w"), clampedW);
    entry.insert(QStringLiteral("h"), clampedH);
    const QString oldSize = entry.value(QStringLiteral("size")).toString();
    QString newSize = QStringLiteral("medium");
    if (clampedW <= 200 && clampedH <= 200) newSize = QStringLiteral("small");
    else if (clampedW <= 200 && clampedH >= 240) newSize = QStringLiteral("tall");
    else if (clampedH >= 240) newSize = QStringLiteral("large");
    entry.insert(QStringLiteral("size"), newSize);
    m_widgetState.insert(widgetId, entry);
    emit widgetStateChanged();
    emit widgetGeometryChanged(widgetId,
                               entry.value(QStringLiteral("x"), 0.0125).toDouble(),
                               entry.value(QStringLiteral("y"), 0.021).toDouble(),
                               clampedW, clampedH);
    if (newSize != oldSize) {
        emit widgetListChanged();
    }
    scheduleSave();
}

void ConfigService::setWidgetSizePreset(const QString &widgetId, const QString &sizeKey)
{
    if (!m_widgetState.contains(widgetId)) return;
    const QString norm = sizeKey.trimmed().toLower();
    if (!utils::isValidWidgetSize(norm.toStdString())) return;
    QVariantMap entry = m_widgetState.value(widgetId).toMap();
    entry.insert(QStringLiteral("size"), norm);
    // Clear manual pixel overrides so standard tile grid dimensions apply cleanly
    entry.remove(QStringLiteral("w"));
    entry.remove(QStringLiteral("h"));
    m_widgetState.insert(widgetId, entry);
    emit widgetStateChanged();
    emit widgetListChanged();
    save();
}

void ConfigService::setWidgetOption(const QString &widgetId, const QString &key, const QVariant &value)
{
    if (!m_widgetState.contains(widgetId) || key.trimmed().isEmpty()) return;
    QVariantMap entry = m_widgetState.value(widgetId).toMap();
    entry.insert(key.trimmed(), value);
    m_widgetState.insert(widgetId, entry);
    emit widgetStateChanged();
    emit widgetListChanged();
    save();
}

void ConfigService::setWidgetEnabled(const QString &widgetId, bool enabled)
{
    if (!m_widgetState.contains(widgetId)) return;
    QVariantMap entry = m_widgetState.value(widgetId).toMap();
    if (entry.value(QStringLiteral("enabled"), true).toBool() == enabled) return;
    entry.insert(QStringLiteral("enabled"), enabled);
    m_widgetState.insert(widgetId, entry);
    emit widgetStateChanged();
    emit widgetListChanged();
    save();
}

QVariantMap ConfigService::widgetConfig(const QString &widgetId) const
{
    return m_widgetState.value(widgetId).toMap();
}

bool ConfigService::isWidgetEnabled(const QString &widgetId) const
{
    if (m_widgetState.contains(widgetId)) {
        return m_widgetState.value(widgetId).toMap().value(QStringLiteral("enabled"), true).toBool();
    }
    // Check if any widget instance of this type is enabled (for polling services)
    for (auto it = m_widgetState.constBegin(); it != m_widgetState.constEnd(); ++it) {
        const QVariantMap m = it.value().toMap();
        if (m.value(QStringLiteral("type")).toString() == widgetId &&
            m.value(QStringLiteral("enabled"), true).toBool()) {
            return true;
        }
    }
    return false;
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
