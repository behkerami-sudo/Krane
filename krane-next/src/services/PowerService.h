#pragma once

#include <QObject>
#include <QString>
#include <QStringList>
#include <QTimer>

namespace krane {

class PowerService : public QObject {
    Q_OBJECT

    Q_PROPERTY(bool hasBattery READ hasBattery NOTIFY batteryChanged)
    Q_PROPERTY(int batteryPercent READ batteryPercent NOTIFY batteryChanged)
    Q_PROPERTY(bool charging READ charging NOTIFY batteryChanged)
    Q_PROPERTY(bool onAcPower READ onAcPower NOTIFY batteryChanged)
    Q_PROPERTY(QString batteryIcon READ batteryIcon NOTIFY batteryChanged)
    Q_PROPERTY(QString timeText READ timeText NOTIFY batteryChanged)
    Q_PROPERTY(bool canSuspend READ canSuspend CONSTANT)

public:
    explicit PowerService(QObject *parent = nullptr);

    bool hasBattery() const { return m_hasBattery; }
    int batteryPercent() const { return m_batteryPercent; }
    bool charging() const { return m_charging; }
    bool onAcPower() const { return m_onAcPower; }
    QString batteryIcon() const;
    QString timeText() const { return m_timeText; }
    bool canSuspend() const { return m_canSuspend; }

    Q_INVOKABLE void refreshBattery();
    Q_INVOKABLE void lockScreen();
    Q_INVOKABLE void suspend();
    Q_INVOKABLE void reboot();
    Q_INVOKABLE void powerOff();
    Q_INVOKABLE void logOut();

signals:
    void batteryChanged();
    void actionFailed(const QString &message);
    void lowBatteryWarning(int percent);

private slots:
    void onUPowerPropertiesChanged(const QString &interface, const QVariantMap &changed, const QStringList &invalidated);

private:
    void subscribeSignals();
    void probeCapabilities();
    bool readSysfsBatteryFallback();
    void callLogin1(const QString &method);
    static QString formatSeconds(qint64 seconds);

    bool m_hasBattery = false;
    int m_batteryPercent = 100;
    bool m_charging = false;
    bool m_onAcPower = true;
    bool m_canSuspend = true;
    bool m_warned15 = false;
    bool m_warned5 = false;
    QString m_timeText;
    QString m_displayDevicePath = QStringLiteral("/org/freedesktop/UPower/devices/DisplayDevice");
    QTimer m_pollTimer;
};

} // namespace krane
