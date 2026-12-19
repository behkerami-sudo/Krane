#include "ConfigService.h"
#include "CoreUtils.h"

#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QFontDatabase>
#include <QIcon>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QLoggingCategory>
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
    // Balanced 2-column dashboard layout on 1920x1200 (safe on 1200x1920 via DesktopLayer clamping)
    if (!m_widgetState.contains(QStringLiteral("clock"))) {
        m_widgetState.insert(QStringLiteral("clock"), QVariantMap{
            {QStringLiteral("enabled"), true},
            {QStringLiteral("x"), 0.016},
            {QStringLiteral("y"), 0.024},
        });
    }
    if (!m_widgetState.contains(QStringLiteral("weather"))) {
        m_widgetState.insert(QStringLiteral("weather"), QVariantMap{
            {QStringLiteral("enabled"), true},
            {QStringLiteral("x"), 0.172},
            {QStringLiteral("y"), 0.024},
            {QStringLiteral("w"), 284},
            {QStringLiteral("h"), 152},
        });
    }
    if (!m_widgetState.contains(QStringLiteral("calendar"))) {
        m_widgetState.insert(QStringLiteral("calendar"), QVariantMap{
            {QStringLiteral("enabled"), true},
            {QStringLiteral("x"), 0.016},
            {QStringLiteral("y"), 0.172},
        });
    }
    if (!m_widgetState.contains(QStringLiteral("sysmon"))) {
        m_widgetState.insert(QStringLiteral("sysmon"), QVariantMap{
            {QStringLiteral("enabled"), true},
            {QStringLiteral("x"), 0.172},
            {QStringLiteral("y"), 0.172},
        });
    }
    if (!m_widgetState.contains(QStringLiteral("media"))) {
        m_widgetState.insert(QStringLiteral("media"), QVariantMap{
            {QStringLiteral("enabled"), true},
            {QStringLiteral("x"), 0.016},
            {QStringLiteral("y"), 0.320},
        });
    }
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
    const int oldPanelH = m_panelHeight;
    const int oldPanelW = m_panelWidthPercent;
    const bool oldPanelFloat = m_panelFloating;
    const int oldPanelHM = m_panelHorizontalMargin;
    const int oldPanelBM = m_panelBottomMargin;
    const int oldPanelRadius = m_panelCornerRadius;
    const bool oldPanelRun = m_panelShowRunningApps;
    const bool oldPanelPin = m_panelShowPinnedApps;
    const QString oldPanelAlign = m_panelIconAlignment;
    const bool oldPanelInd = m_panelShowActiveIndicator;

    const QString oldWpPath = m_wallpaperPath;
    const QString oldWpFit = m_wallpaperFit;
    const QString oldWpDir = m_wallpaperDir;
    const int oldSlide = m_slideshowSeconds;
    const bool oldShowW = m_showWidgets;
    const QVariantMap oldWidgets = m_widgetState;

    const bool oldTouch = m_touchMode;
    const bool oldAnim = m_animationsEnabled;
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

    // Bottom panel
    if (root.contains(QStringLiteral("panelVisibility"))) {
        const QString vis = root.value(QStringLiteral("panelVisibility")).toString(m_panelVisibility).trimmed().toLower();
        if (utils::isValidPanelVisibility(vis.toStdString())) {
            m_panelVisibility = vis;
        }
    }
    m_panelHeight = utils::clampPanelHeight(root.value(QStringLiteral("panelHeight")).toInt(m_panelHeight));
    m_panelWidthPercent = utils::clampPanelWidthPercent(root.value(QStringLiteral("panelWidthPercent")).toInt(m_panelWidthPercent));
    m_panelFloating = root.value(QStringLiteral("panelFloating")).toBool(m_panelFloating);
    m_panelHorizontalMargin = utils::clampPanelMargin(root.value(QStringLiteral("panelHorizontalMargin")).toInt(m_panelHorizontalMargin));
    m_panelBottomMargin = utils::clampPanelMargin(root.value(QStringLiteral("panelBottomMargin")).toInt(m_panelBottomMargin));
    m_panelCornerRadius = utils::clampCornerRadius(root.value(QStringLiteral("panelCornerRadius")).toInt(m_panelCornerRadius));
    m_panelShowRunningApps = root.value(QStringLiteral("panelShowRunningApps")).toBool(m_panelShowRunningApps);
    m_panelShowPinnedApps = root.value(QStringLiteral("panelShowPinnedApps")).toBool(m_panelShowPinnedApps);
    if (root.contains(QStringLiteral("panelIconAlignment"))) {
        const QString align = root.value(QStringLiteral("panelIconAlignment")).toString(m_panelIconAlignment).trimmed().toLower();
        if (utils::isValidPanelAlignment(align.toStdString())) {
            m_panelIconAlignment = align;
        }
    }
    m_panelShowActiveIndicator = root.value(QStringLiteral("panelShowActiveIndicator")).toBool(m_panelShowActiveIndicator);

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
    if (m_panelHeight != oldPanelH) emit panelHeightChanged();
    if (m_panelWidthPercent != oldPanelW) emit panelWidthPercentChanged();
    if (m_panelFloating != oldPanelFloat) emit panelFloatingChanged();
    if (m_panelHorizontalMargin != oldPanelHM) emit panelHorizontalMarginChanged();
    if (m_panelBottomMargin != oldPanelBM) emit panelBottomMarginChanged();
    if (m_panelCornerRadius != oldPanelRadius) emit panelCornerRadiusChanged();
    if (m_panelShowRunningApps != oldPanelRun) emit panelShowRunningAppsChanged();
    if (m_panelShowPinnedApps != oldPanelPin) emit panelShowPinnedAppsChanged();
    if (m_panelIconAlignment != oldPanelAlign) emit panelIconAlignmentChanged();
    if (m_panelShowActiveIndicator != oldPanelInd) emit panelShowActiveIndicatorChanged();

    if (m_wallpaperPath != oldWpPath) emit wallpaperPathChanged();
    if (m_wallpaperFit != oldWpFit) emit wallpaperFitChanged();
    if (m_wallpaperDir != oldWpDir) emit wallpaperDirChanged();
    if (m_slideshowSeconds != oldSlide) emit slideshowSecondsChanged();
    if (m_showWidgets != oldShowW) emit showWidgetsChanged();
    if (m_widgetState != oldWidgets) emit widgetStateChanged();

    if (m_touchMode != oldTouch) emit touchModeChanged();
    if (m_animationsEnabled != oldAnim) emit animationsEnabledChanged();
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

    // Bottom panel
    root.insert(QStringLiteral("panelVisibility"), m_panelVisibility);
    root.insert(QStringLiteral("panelHeight"), m_panelHeight);
    root.insert(QStringLiteral("panelWidthPercent"), m_panelWidthPercent);
    root.insert(QStringLiteral("panelFloating"), m_panelFloating);
    root.insert(QStringLiteral("panelHorizontalMargin"), m_panelHorizontalMargin);
    root.insert(QStringLiteral("panelBottomMargin"), m_panelBottomMargin);
    root.insert(QStringLiteral("panelCornerRadius"), m_panelCornerRadius);
    root.insert(QStringLiteral("panelShowRunningApps"), m_panelShowRunningApps);
    root.insert(QStringLiteral("panelShowPinnedApps"), m_panelShowPinnedApps);
    root.insert(QStringLiteral("panelIconAlignment"), m_panelIconAlignment);
    root.insert(QStringLiteral("panelShowActiveIndicator"), m_panelShowActiveIndicator);

    // Wallpaper & widgets
    root.insert(QStringLiteral("wallpaperPath"), m_wallpaperPath);
    root.insert(QStringLiteral("wallpaperFit"), m_wallpaperFit);
    root.insert(QStringLiteral("wallpaperDir"), m_wallpaperDir);
    root.insert(QStringLiteral("slideshowSeconds"), m_slideshowSeconds);
    root.insert(QStringLiteral("showWidgets"), m_showWidgets);

    // Tablet, display & motion
    root.insert(QStringLiteral("touchMode"), m_touchMode);
    root.insert(QStringLiteral("animationsEnabled"), m_animationsEnabled);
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

void ConfigService::setPanelHeight(int height)
{
    height = utils::clampPanelHeight(height);
    if (m_panelHeight == height) return;
    m_panelHeight = height;
    emit panelHeightChanged();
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
    setColorMode(QStringLiteral("dark"));
    setFontFamily(QStringLiteral("Noto Sans"));
    setFontSize(15);
    setFontScale(1.0);
    setAccentColor(QStringLiteral("#2196F3"));
    setIconTheme(QString());
}

void ConfigService::resetPanelDefaults()
{
    setPanelVisibility(QStringLiteral("always"));
    setPanelHeight(64);
    setPanelWidthPercent(100);
    setPanelFloating(false);
    setPanelHorizontalMargin(16);
    setPanelBottomMargin(10);
    setPanelCornerRadius(20);
    setPanelShowRunningApps(true);
    setPanelShowPinnedApps(true);
    setPanelIconAlignment(QStringLiteral("left"));
    setPanelShowActiveIndicator(true);
    setShowWindowLabels(true);
}

void ConfigService::resetAnimationDefaults()
{
    setAnimationsEnabled(true);
    setAnimationIntensity(QStringLiteral("balanced"));
    setAnimationSpeed(1.0);
    setReduceMotion(false);
}

void ConfigService::resetWidgetLayout()
{
    m_widgetState.clear();
    ensureDefaultWidgets();
    emit widgetStateChanged();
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

void ConfigService::setWidgetSize(const QString &widgetId, int w, int h)
{
    QVariantMap entry = m_widgetState.value(widgetId).toMap();
    entry.insert(QStringLiteral("w"), qBound(184, w, 460));
    entry.insert(QStringLiteral("h"), qBound(104, h, 260));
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
