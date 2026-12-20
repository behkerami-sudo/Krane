#pragma once

#include <QObject>
#include <QString>
#include <QTimer>

namespace krane {

class ShellState : public QObject {
    Q_OBJECT

    Q_PROPERTY(QString activePopup READ activePopup WRITE setActivePopup NOTIFY activePopupChanged)
    Q_PROPERTY(bool launcherOpen READ launcherOpen NOTIFY activePopupChanged)
    Q_PROPERTY(bool paletteOpen READ paletteOpen NOTIFY activePopupChanged)
    Q_PROPERTY(bool controlCenterOpen READ controlCenterOpen NOTIFY activePopupChanged)
    Q_PROPERTY(bool notificationsOpen READ notificationsOpen NOTIFY activePopupChanged)
    Q_PROPERTY(bool settingsOpen READ settingsOpen NOTIFY activePopupChanged)
    Q_PROPERTY(bool filesOpen READ filesOpen NOTIFY activePopupChanged)
    Q_PROPERTY(bool anyPopupOpen READ anyPopupOpen NOTIFY activePopupChanged)
    Q_PROPERTY(QString settingsSection READ settingsSection WRITE setSettingsSection NOTIFY settingsSectionChanged)

    Q_PROPERTY(bool osdVisible READ osdVisible NOTIFY osdChanged)
    Q_PROPERTY(QString osdIcon READ osdIcon NOTIFY osdChanged)
    Q_PROPERTY(QString osdLabel READ osdLabel NOTIFY osdChanged)
    Q_PROPERTY(double osdValue READ osdValue NOTIFY osdChanged)

public:
    explicit ShellState(QObject *parent = nullptr);

    QString activePopup() const { return m_activePopup; }
    void setActivePopup(const QString &popup);

    bool launcherOpen() const { return m_activePopup == QStringLiteral("launcher"); }
    bool paletteOpen() const { return m_activePopup == QStringLiteral("palette"); }
    bool controlCenterOpen() const { return m_activePopup == QStringLiteral("control"); }
    bool notificationsOpen() const { return m_activePopup == QStringLiteral("notifications"); }
    bool settingsOpen() const { return m_activePopup == QStringLiteral("settings"); }
    bool filesOpen() const { return m_activePopup == QStringLiteral("files"); }
    bool anyPopupOpen() const { return !m_activePopup.isEmpty(); }

    QString settingsSection() const { return m_settingsSection; }
    void setSettingsSection(const QString &section);

    bool osdVisible() const { return m_osdVisible; }
    QString osdIcon() const { return m_osdIcon; }
    QString osdLabel() const { return m_osdLabel; }
    double osdValue() const { return m_osdValue; }

    Q_INVOKABLE void togglePopup(const QString &popup);
    Q_INVOKABLE void openSettings(const QString &section = QStringLiteral("appearance"));
    Q_INVOKABLE void closeAllPopups();
    Q_INVOKABLE void showOsd(const QString &icon, const QString &label, double normalizedValue);

signals:
    void activePopupChanged();
    void settingsSectionChanged();
    void osdChanged();

private:
    QString m_activePopup;
    QString m_settingsSection = QStringLiteral("appearance");
    bool m_osdVisible = false;
    QString m_osdIcon;
    QString m_osdLabel;
    double m_osdValue = 0.0;
    QTimer m_osdTimer;
};

} // namespace krane
