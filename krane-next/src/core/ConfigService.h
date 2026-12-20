#pragma once

#include <QObject>
#include <QString>
#include <QStringList>
#include <QTimer>
#include <QVariantMap>

namespace krane {

class ConfigService : public QObject {
    Q_OBJECT

    Q_PROPERTY(QStringList pinnedApps READ pinnedApps WRITE setPinnedApps NOTIFY pinnedAppsChanged)
    Q_PROPERTY(bool showWindowLabels READ showWindowLabels WRITE setShowWindowLabels NOTIFY showWindowLabelsChanged)
    Q_PROPERTY(bool use24HourClock READ use24HourClock WRITE setUse24HourClock NOTIFY use24HourClockChanged)
    Q_PROPERTY(bool doNotDisturb READ doNotDisturb WRITE setDoNotDisturb NOTIFY doNotDisturbChanged)
    Q_PROPERTY(QString accentColor READ accentColor WRITE setAccentColor NOTIFY accentColorChanged)

    // Appearance settings
    Q_PROPERTY(QString colorMode READ colorMode WRITE setColorMode NOTIFY colorModeChanged)
    Q_PROPERTY(QString fontFamily READ fontFamily WRITE setFontFamily NOTIFY fontFamilyChanged)
    Q_PROPERTY(int fontSize READ fontSize WRITE setFontSize NOTIFY fontSizeChanged)
    Q_PROPERTY(double fontScale READ fontScale WRITE setFontScale NOTIFY fontScaleChanged)
    Q_PROPERTY(QString iconTheme READ iconTheme WRITE setIconTheme NOTIFY iconThemeChanged)
    Q_PROPERTY(int iconThemeRevision READ iconThemeRevision NOTIFY iconThemeRevisionChanged)

    // Panel / taskbar settings
    Q_PROPERTY(QString panelVisibility READ panelVisibility WRITE setPanelVisibility NOTIFY panelVisibilityChanged)
    Q_PROPERTY(QString panelPosition READ panelPosition WRITE setPanelPosition NOTIFY panelPositionChanged)
    Q_PROPERTY(int panelHeight READ panelHeight WRITE setPanelHeight NOTIFY panelHeightChanged)
    Q_PROPERTY(int panelIconSize READ panelIconSize WRITE setPanelIconSize NOTIFY panelIconSizeChanged)
    Q_PROPERTY(double panelOpacity READ panelOpacity WRITE setPanelOpacity NOTIFY panelOpacityChanged)
    Q_PROPERTY(int panelWidthPercent READ panelWidthPercent WRITE setPanelWidthPercent NOTIFY panelWidthPercentChanged)
    Q_PROPERTY(bool panelFloating READ panelFloating WRITE setPanelFloating NOTIFY panelFloatingChanged)
    Q_PROPERTY(int panelHorizontalMargin READ panelHorizontalMargin WRITE setPanelHorizontalMargin NOTIFY panelHorizontalMarginChanged)
    Q_PROPERTY(int panelBottomMargin READ panelBottomMargin WRITE setPanelBottomMargin NOTIFY panelBottomMarginChanged)
    Q_PROPERTY(int panelCornerRadius READ panelCornerRadius WRITE setPanelCornerRadius NOTIFY panelCornerRadiusChanged)
    Q_PROPERTY(bool panelShowRunningApps READ panelShowRunningApps WRITE setPanelShowRunningApps NOTIFY panelShowRunningAppsChanged)
    Q_PROPERTY(bool panelShowPinnedApps READ panelShowPinnedApps WRITE setPanelShowPinnedApps NOTIFY panelShowPinnedAppsChanged)
    Q_PROPERTY(bool panelShowClock READ panelShowClock WRITE setPanelShowClock NOTIFY panelShowClockChanged)
    Q_PROPERTY(bool panelShowLauncher READ panelShowLauncher WRITE setPanelShowLauncher NOTIFY panelShowLauncherChanged)
    Q_PROPERTY(bool panelShowTray READ panelShowTray WRITE setPanelShowTray NOTIFY panelShowTrayChanged)
    Q_PROPERTY(QString panelIconAlignment READ panelIconAlignment WRITE setPanelIconAlignment NOTIFY panelIconAlignmentChanged)
    Q_PROPERTY(bool panelShowActiveIndicator READ panelShowActiveIndicator WRITE setPanelShowActiveIndicator NOTIFY panelShowActiveIndicatorChanged)

    // Window controls & title bar settings (Windows 11-inspired touch controls)
    Q_PROPERTY(int windowTitleBarHeight READ windowTitleBarHeight WRITE setWindowTitleBarHeight NOTIFY windowTitleBarHeightChanged)
    Q_PROPERTY(int windowControlSize READ windowControlSize WRITE setWindowControlSize NOTIFY windowControlSizeChanged)
    Q_PROPERTY(bool windowRoundedCorners READ windowRoundedCorners WRITE setWindowRoundedCorners NOTIFY windowRoundedCornersChanged)
    Q_PROPERTY(bool windowCloseRedHover READ windowCloseRedHover WRITE setWindowCloseRedHover NOTIFY windowCloseRedHoverChanged)

    // Wallpaper & desktop widgets
    Q_PROPERTY(QString wallpaperPath READ wallpaperPath WRITE setWallpaperPath NOTIFY wallpaperPathChanged)
    Q_PROPERTY(QString wallpaperFit READ wallpaperFit WRITE setWallpaperFit NOTIFY wallpaperFitChanged)
    Q_PROPERTY(QString wallpaperDir READ wallpaperDir WRITE setWallpaperDir NOTIFY wallpaperDirChanged)
    Q_PROPERTY(int slideshowSeconds READ slideshowSeconds WRITE setSlideshowSeconds NOTIFY slideshowSecondsChanged)
    Q_PROPERTY(bool showWidgets READ showWidgets WRITE setShowWidgets NOTIFY showWidgetsChanged)
    Q_PROPERTY(bool editWidgets READ editWidgets WRITE setEditWidgets NOTIFY editWidgetsChanged)
    Q_PROPERTY(QVariantMap widgetState READ widgetState NOTIFY widgetStateChanged)
    Q_PROPERTY(QVariantList widgetList READ widgetEntries NOTIFY widgetListChanged)

    // Tablet, display, and motion settings
    Q_PROPERTY(bool touchMode READ touchMode WRITE setTouchMode NOTIFY touchModeChanged)
    Q_PROPERTY(bool animationsEnabled READ animationsEnabled WRITE setAnimationsEnabled NOTIFY animationsEnabledChanged)
    Q_PROPERTY(QString ambientAnimations READ ambientAnimations WRITE setAmbientAnimations NOTIFY ambientAnimationsChanged)
    Q_PROPERTY(QString animationIntensity READ animationIntensity WRITE setAnimationIntensity NOTIFY animationIntensityChanged)
    Q_PROPERTY(double animationSpeed READ animationSpeed WRITE setAnimationSpeed NOTIFY animationSpeedChanged)
    Q_PROPERTY(bool reduceMotion READ reduceMotion WRITE setReduceMotion NOTIFY reduceMotionChanged)
    Q_PROPERTY(bool autoRotate READ autoRotate WRITE setAutoRotate NOTIFY autoRotateChanged)
    Q_PROPERTY(QString rotation READ rotation WRITE setRotation NOTIFY rotationChanged)
    Q_PROPERTY(QString keyboardCommand READ keyboardCommand WRITE setKeyboardCommand NOTIFY keyboardCommandChanged)

    // Weather widget settings
    Q_PROPERTY(QString weatherCity READ weatherCity NOTIFY weatherLocationChanged)
    Q_PROPERTY(QString weatherCountry READ weatherCountry NOTIFY weatherLocationChanged)
    Q_PROPERTY(double weatherLatitude READ weatherLatitude NOTIFY weatherLocationChanged)
    Q_PROPERTY(double weatherLongitude READ weatherLongitude NOTIFY weatherLocationChanged)
    Q_PROPERTY(QString weatherUnit READ weatherUnit WRITE setWeatherUnit NOTIFY weatherUnitChanged)
    Q_PROPERTY(int weatherRefreshMinutes READ weatherRefreshMinutes WRITE setWeatherRefreshMinutes NOTIFY weatherRefreshMinutesChanged)
    Q_PROPERTY(bool weatherShowHighLow READ weatherShowHighLow WRITE setWeatherShowHighLow NOTIFY weatherShowHighLowChanged)

    Q_PROPERTY(QString lastError READ lastError NOTIFY errorChanged)
    Q_PROPERTY(QString lastSystemThemeStatus READ lastSystemThemeStatus NOTIFY systemThemeStatusChanged)

public:
    explicit ConfigService(QObject *parent = nullptr);
    ~ConfigService() override;

    QString configFilePath() const;

    QStringList pinnedApps() const { return m_pinnedApps; }
    void setPinnedApps(const QStringList &apps);

    bool showWindowLabels() const { return m_showWindowLabels; }
    void setShowWindowLabels(bool show);

    bool use24HourClock() const { return m_use24HourClock; }
    void setUse24HourClock(bool use24);

    bool doNotDisturb() const { return m_doNotDisturb; }
    void setDoNotDisturb(bool dnd);

    QString accentColor() const { return m_accentColor; }
    void setAccentColor(const QString &color);

    // Appearance
    QString colorMode() const { return m_colorMode; }
    void setColorMode(const QString &mode);

    QString fontFamily() const { return m_fontFamily; }
    void setFontFamily(const QString &family);

    int fontSize() const { return m_fontSize; }
    void setFontSize(int size);

    double fontScale() const { return m_fontScale; }
    void setFontScale(double scale);

    QString iconTheme() const { return m_iconTheme; }
    void setIconTheme(const QString &theme);

    int iconThemeRevision() const { return m_iconThemeRevision; }
    Q_INVOKABLE void bumpIconThemeRevision();

    Q_INVOKABLE QStringList availableIconThemes() const;
    Q_INVOKABLE QStringList availableFontFamilies() const;
    Q_INVOKABLE QString resolveEffectiveIconTheme() const;

    // Panel / taskbar
    QString panelVisibility() const { return m_panelVisibility; }
    void setPanelVisibility(const QString &mode);

    QString panelPosition() const { return m_panelPosition; }
    void setPanelPosition(const QString &pos);

    int panelHeight() const { return m_panelHeight; }
    void setPanelHeight(int height);

    int panelIconSize() const { return m_panelIconSize; }
    void setPanelIconSize(int size);

    double panelOpacity() const { return m_panelOpacity; }
    void setPanelOpacity(double opacity);

    int panelWidthPercent() const { return m_panelWidthPercent; }
    void setPanelWidthPercent(int pct);

    bool panelFloating() const { return m_panelFloating; }
    void setPanelFloating(bool floating);

    int panelHorizontalMargin() const { return m_panelHorizontalMargin; }
    void setPanelHorizontalMargin(int margin);

    int panelBottomMargin() const { return m_panelBottomMargin; }
    void setPanelBottomMargin(int margin);

    int panelCornerRadius() const { return m_panelCornerRadius; }
    void setPanelCornerRadius(int radius);

    bool panelShowRunningApps() const { return m_panelShowRunningApps; }
    void setPanelShowRunningApps(bool show);

    bool panelShowPinnedApps() const { return m_panelShowPinnedApps; }
    void setPanelShowPinnedApps(bool show);

    bool panelShowClock() const { return m_panelShowClock; }
    void setPanelShowClock(bool show);

    bool panelShowLauncher() const { return m_panelShowLauncher; }
    void setPanelShowLauncher(bool show);

    bool panelShowTray() const { return m_panelShowTray; }
    void setPanelShowTray(bool show);

    QString panelIconAlignment() const { return m_panelIconAlignment; }
    void setPanelIconAlignment(const QString &alignment);

    bool panelShowActiveIndicator() const { return m_panelShowActiveIndicator; }
    void setPanelShowActiveIndicator(bool show);

    // Window controls & title bar
    int windowTitleBarHeight() const { return m_windowTitleBarHeight; }
    void setWindowTitleBarHeight(int px);

    int windowControlSize() const { return m_windowControlSize; }
    void setWindowControlSize(int px);

    bool windowRoundedCorners() const { return m_windowRoundedCorners; }
    void setWindowRoundedCorners(bool enabled);

    bool windowCloseRedHover() const { return m_windowCloseRedHover; }
    void setWindowCloseRedHover(bool enabled);

    // Wallpaper & widgets
    QString wallpaperPath() const { return m_wallpaperPath; }
    void setWallpaperPath(const QString &path);

    QString wallpaperFit() const { return m_wallpaperFit; }
    void setWallpaperFit(const QString &fit);

    QString wallpaperDir() const { return m_wallpaperDir; }
    void setWallpaperDir(const QString &dir);

    int slideshowSeconds() const { return m_slideshowSeconds; }
    void setSlideshowSeconds(int seconds);

    bool showWidgets() const { return m_showWidgets; }
    void setShowWidgets(bool show);

    bool editWidgets() const { return m_editWidgets; }
    void setEditWidgets(bool edit);

    QVariantMap widgetState() const { return m_widgetState; }

    // Tablet, display & motion
    bool touchMode() const { return m_touchMode; }
    void setTouchMode(bool enabled);

    bool animationsEnabled() const { return m_animationsEnabled; }
    void setAnimationsEnabled(bool enabled);

    QString ambientAnimations() const { return m_ambientAnimations; }
    void setAmbientAnimations(const QString &mode);

    QString animationIntensity() const { return m_animationIntensity; }
    void setAnimationIntensity(const QString &intensity);

    double animationSpeed() const { return m_animationSpeed; }
    void setAnimationSpeed(double speed);

    bool reduceMotion() const { return m_reduceMotion; }
    void setReduceMotion(bool reduce);

    bool autoRotate() const { return m_autoRotate; }
    void setAutoRotate(bool enabled);

    QString rotation() const { return m_rotation; }
    void setRotation(const QString &rot);

    QString keyboardCommand() const { return m_keyboardCommand; }
    void setKeyboardCommand(const QString &cmd);

    // Weather
    QString weatherCity() const { return m_weatherCity; }
    QString weatherCountry() const { return m_weatherCountry; }
    double weatherLatitude() const { return m_weatherLatitude; }
    double weatherLongitude() const { return m_weatherLongitude; }
    QString weatherUnit() const { return m_weatherUnit; }
    void setWeatherUnit(const QString &unit);
    int weatherRefreshMinutes() const { return m_weatherRefreshMinutes; }
    void setWeatherRefreshMinutes(int minutes);
    bool weatherShowHighLow() const { return m_weatherShowHighLow; }
    void setWeatherShowHighLow(bool show);
    Q_INVOKABLE void setWeatherLocation(const QString &city, const QString &country, double lat, double lon);
    Q_INVOKABLE void clearWeatherLocation();

    QString lastError() const { return m_lastError; }

    Q_INVOKABLE void load();
    Q_INVOKABLE bool save();
    Q_INVOKABLE void togglePin(const QString &desktopId);
    Q_INVOKABLE bool isPinned(const QString &desktopId) const;
    Q_INVOKABLE void setWidgetPosition(const QString &widgetId, double normX, double normY);
    Q_INVOKABLE void setWidgetSize(const QString &widgetId, int w, int h);
    Q_INVOKABLE void setWidgetSizePreset(const QString &widgetId, const QString &sizeKey);
    Q_INVOKABLE void setWidgetEnabled(const QString &widgetId, bool enabled);
    Q_INVOKABLE bool addWidget(const QString &widgetType);
    Q_INVOKABLE bool removeWidget(const QString &widgetId);
    Q_INVOKABLE void moveWidgetOrder(const QString &widgetId, int delta);
    Q_INVOKABLE void setWidgetOption(const QString &widgetId, const QString &key, const QVariant &value);
    Q_INVOKABLE QVariantList widgetCatalog() const;
    Q_INVOKABLE QVariantList widgetEntries() const;
    Q_INVOKABLE QVariantMap widgetConfig(const QString &widgetId) const;
    Q_INVOKABLE bool isWidgetEnabled(const QString &widgetId) const;
    Q_INVOKABLE bool hasWidgetType(const QString &widgetType) const;
    Q_INVOKABLE void nextWallpaper();
    Q_INVOKABLE void cycleWallpaperFit();

    QString lastSystemThemeStatus() const { return m_lastSystemThemeStatus; }
    Q_INVOKABLE bool applySystemTheme(const QString &mode = QString());

    Q_INVOKABLE void resetAppearanceDefaults();
    Q_INVOKABLE void resetPanelDefaults();
    Q_INVOKABLE void resetWindowDefaults();
    Q_INVOKABLE void resetAnimationDefaults();
    Q_INVOKABLE void resetWidgetLayout();
    Q_INVOKABLE void applyReferenceShowcaseLayout();

signals:
    void pinnedAppsChanged();
    void showWindowLabelsChanged();
    void use24HourClockChanged();
    void doNotDisturbChanged();
    void accentColorChanged();

    void colorModeChanged();
    void fontFamilyChanged();
    void fontSizeChanged();
    void fontScaleChanged();
    void iconThemeChanged();
    void iconThemeRevisionChanged();

    void panelVisibilityChanged();
    void panelPositionChanged();
    void panelHeightChanged();
    void panelIconSizeChanged();
    void panelOpacityChanged();
    void panelWidthPercentChanged();
    void panelFloatingChanged();
    void panelHorizontalMarginChanged();
    void panelBottomMarginChanged();
    void panelCornerRadiusChanged();
    void panelShowRunningAppsChanged();
    void panelShowPinnedAppsChanged();
    void panelShowClockChanged();
    void panelShowLauncherChanged();
    void panelShowTrayChanged();
    void panelIconAlignmentChanged();
    void panelShowActiveIndicatorChanged();

    void windowTitleBarHeightChanged();
    void windowControlSizeChanged();
    void windowRoundedCornersChanged();
    void windowCloseRedHoverChanged();

    void wallpaperPathChanged();
    void wallpaperFitChanged();
    void wallpaperDirChanged();
    void slideshowSecondsChanged();
    void showWidgetsChanged();
    void editWidgetsChanged();
    void widgetStateChanged();
    void widgetListChanged();
    void widgetGeometryChanged(const QString &widgetId, double x, double y, int w, int h);

    void touchModeChanged();
    void animationsEnabledChanged();
    void ambientAnimationsChanged();
    void animationIntensityChanged();
    void animationSpeedChanged();
    void reduceMotionChanged();
    void autoRotateChanged();
    void rotationChanged();
    void keyboardCommandChanged();
    void weatherLocationChanged();
    void weatherUnitChanged();
    void weatherRefreshMinutesChanged();
    void weatherShowHighLowChanged();
    void errorChanged();
    void systemThemeStatusChanged();

private:
    void ensureDefaultWidgets();
    void updateSlideshowTimer();
    void scheduleSave();
    void setError(const QString &msg);
    QStringList scanWallpaperDirectory() const;
    QStringList iconSearchDirectories() const;

    QStringList m_pinnedApps;
    bool m_showWindowLabels = true;
    bool m_use24HourClock = true;
    bool m_doNotDisturb = false;
    QString m_accentColor = QStringLiteral("#D32F2F");

    // Appearance defaults (Material geometric minimal light + restrained red)
    QString m_colorMode = QStringLiteral("light");
    QString m_fontFamily = QStringLiteral("Noto Sans");
    int m_fontSize = 15;
    double m_fontScale = 1.0;
    QString m_iconTheme; // empty -> auto-detect best installed (prefers Papirus-Dark)
    int m_iconThemeRevision = 0;

    // Panel / taskbar defaults (refined floating centered tablet OS dock)
    QString m_panelVisibility = QStringLiteral("always");
    QString m_panelPosition = QStringLiteral("bottom");
    int m_panelHeight = 66;
    int m_panelIconSize = 28;
    double m_panelOpacity = 0.96;
    int m_panelWidthPercent = 94;
    bool m_panelFloating = true;
    int m_panelHorizontalMargin = 18;
    int m_panelBottomMargin = 10;
    int m_panelCornerRadius = 22;
    bool m_panelShowRunningApps = true;
    bool m_panelShowPinnedApps = true;
    bool m_panelShowClock = true;
    bool m_panelShowLauncher = true;
    bool m_panelShowTray = true;
    QString m_panelIconAlignment = QStringLiteral("center");
    bool m_panelShowActiveIndicator = true;

    // Window control & title bar defaults (touch-friendly flat OS chrome)
    int m_windowTitleBarHeight = 46;
    int m_windowControlSize = 44;
    bool m_windowRoundedCorners = true;
    bool m_windowCloseRedHover = true;

    // Wallpaper & widgets
    QString m_wallpaperPath;
    QString m_wallpaperFit = QStringLiteral("crop");
    QString m_wallpaperDir;
    int m_slideshowSeconds = 0;
    bool m_showWidgets = true;
    bool m_editWidgets = false;
    QVariantMap m_widgetState;

    // Tablet, display & motion defaults (Balanced profile tuned for MT8183)
    bool m_touchMode = true;
    bool m_animationsEnabled = true;
    QString m_ambientAnimations = QStringLiteral("smart");
    QString m_animationIntensity = QStringLiteral("balanced");
    double m_animationSpeed = 1.0;
    bool m_reduceMotion = false;
    bool m_autoRotate = false;
    QString m_rotation = QStringLiteral("normal");
    QString m_keyboardCommand;

    // Weather defaults
    QString m_weatherCity;
    QString m_weatherCountry;
    double m_weatherLatitude = 0.0;
    double m_weatherLongitude = 0.0;
    QString m_weatherUnit = QStringLiteral("C");
    int m_weatherRefreshMinutes = 30;
    bool m_weatherShowHighLow = true;

    QString m_lastError;
    QString m_lastSystemThemeStatus;
    bool m_dirty = false;

    QTimer m_saveTimer;
    QTimer m_slideshowTimer;
};

} // namespace krane
