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
    Q_PROPERTY(int panelHeight READ panelHeight WRITE setPanelHeight NOTIFY panelHeightChanged)
    Q_PROPERTY(bool showWindowLabels READ showWindowLabels WRITE setShowWindowLabels NOTIFY showWindowLabelsChanged)
    Q_PROPERTY(bool use24HourClock READ use24HourClock WRITE setUse24HourClock NOTIFY use24HourClockChanged)
    Q_PROPERTY(bool doNotDisturb READ doNotDisturb WRITE setDoNotDisturb NOTIFY doNotDisturbChanged)
    Q_PROPERTY(QString accentColor READ accentColor WRITE setAccentColor NOTIFY accentColorChanged)

    Q_PROPERTY(QString wallpaperPath READ wallpaperPath WRITE setWallpaperPath NOTIFY wallpaperPathChanged)
    Q_PROPERTY(QString wallpaperFit READ wallpaperFit WRITE setWallpaperFit NOTIFY wallpaperFitChanged)
    Q_PROPERTY(QString wallpaperDir READ wallpaperDir WRITE setWallpaperDir NOTIFY wallpaperDirChanged)
    Q_PROPERTY(int slideshowSeconds READ slideshowSeconds WRITE setSlideshowSeconds NOTIFY slideshowSecondsChanged)

    Q_PROPERTY(bool showWidgets READ showWidgets WRITE setShowWidgets NOTIFY showWidgetsChanged)
    Q_PROPERTY(bool editWidgets READ editWidgets WRITE setEditWidgets NOTIFY editWidgetsChanged)
    Q_PROPERTY(QVariantMap widgetState READ widgetState NOTIFY widgetStateChanged)

    Q_PROPERTY(bool touchMode READ touchMode WRITE setTouchMode NOTIFY touchModeChanged)
    Q_PROPERTY(bool animationsEnabled READ animationsEnabled WRITE setAnimationsEnabled NOTIFY animationsEnabledChanged)
    Q_PROPERTY(bool autoRotate READ autoRotate WRITE setAutoRotate NOTIFY autoRotateChanged)
    Q_PROPERTY(QString rotation READ rotation WRITE setRotation NOTIFY rotationChanged)
    Q_PROPERTY(QString keyboardCommand READ keyboardCommand WRITE setKeyboardCommand NOTIFY keyboardCommandChanged)
    Q_PROPERTY(QString lastError READ lastError NOTIFY errorChanged)

public:
    explicit ConfigService(QObject *parent = nullptr);
    ~ConfigService() override;

    QString configFilePath() const;

    QStringList pinnedApps() const { return m_pinnedApps; }
    void setPinnedApps(const QStringList &apps);

    int panelHeight() const { return m_panelHeight; }
    void setPanelHeight(int height);

    bool showWindowLabels() const { return m_showWindowLabels; }
    void setShowWindowLabels(bool show);

    bool use24HourClock() const { return m_use24HourClock; }
    void setUse24HourClock(bool use24);

    bool doNotDisturb() const { return m_doNotDisturb; }
    void setDoNotDisturb(bool dnd);

    QString accentColor() const { return m_accentColor; }
    void setAccentColor(const QString &color);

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

    bool touchMode() const { return m_touchMode; }
    void setTouchMode(bool enabled);

    bool animationsEnabled() const { return m_animationsEnabled; }
    void setAnimationsEnabled(bool enabled);

    bool autoRotate() const { return m_autoRotate; }
    void setAutoRotate(bool enabled);

    QString rotation() const { return m_rotation; }
    void setRotation(const QString &rot);

    QString keyboardCommand() const { return m_keyboardCommand; }
    void setKeyboardCommand(const QString &cmd);

    QString lastError() const { return m_lastError; }

    Q_INVOKABLE void load();
    Q_INVOKABLE bool save();
    Q_INVOKABLE void togglePin(const QString &desktopId);
    Q_INVOKABLE bool isPinned(const QString &desktopId) const;
    Q_INVOKABLE void setWidgetPosition(const QString &widgetId, double normX, double normY);
    Q_INVOKABLE void setWidgetEnabled(const QString &widgetId, bool enabled);
    Q_INVOKABLE QVariantMap widgetConfig(const QString &widgetId) const;
    Q_INVOKABLE bool isWidgetEnabled(const QString &widgetId) const;
    Q_INVOKABLE void nextWallpaper();
    Q_INVOKABLE void cycleWallpaperFit();

signals:
    void pinnedAppsChanged();
    void panelHeightChanged();
    void showWindowLabelsChanged();
    void use24HourClockChanged();
    void doNotDisturbChanged();
    void accentColorChanged();
    void wallpaperPathChanged();
    void wallpaperFitChanged();
    void wallpaperDirChanged();
    void slideshowSecondsChanged();
    void showWidgetsChanged();
    void editWidgetsChanged();
    void widgetStateChanged();
    void touchModeChanged();
    void animationsEnabledChanged();
    void autoRotateChanged();
    void rotationChanged();
    void keyboardCommandChanged();
    void errorChanged();

private:
    void ensureDefaultWidgets();
    void updateSlideshowTimer();
    void scheduleSave();
    void setError(const QString &msg);
    QStringList scanWallpaperDirectory() const;

    QStringList m_pinnedApps;
    int m_panelHeight = 52;
    bool m_showWindowLabels = true;
    bool m_use24HourClock = true;
    bool m_doNotDisturb = false;
    QString m_accentColor = QStringLiteral("#2196F3");

    QString m_wallpaperPath;
    QString m_wallpaperFit = QStringLiteral("crop");
    QString m_wallpaperDir;
    int m_slideshowSeconds = 0;

    bool m_showWidgets = true;
    bool m_editWidgets = false;
    QVariantMap m_widgetState;

    bool m_touchMode = true;
    bool m_animationsEnabled = true;
    bool m_autoRotate = false;
    QString m_rotation = QStringLiteral("normal");
    QString m_keyboardCommand;

    QString m_lastError;
    bool m_dirty = false;

    QTimer m_saveTimer;
    QTimer m_slideshowTimer;
};

} // namespace krane
