#pragma once

#include <QObject>
#include <QString>
#include <QTimer>

namespace krane {

class PowerService : public QObject {
    Q_OBJECT

    Q_PROPERTY(bool hasBattery READ hasBattery NOTIFY batteryChanged)
    Q_PROPERTY(int batteryPercent READ batteryPercent NOTIFY batteryChanged)
    Q_PROPERTY(bool charging READ charging NOTIFY batteryChanged)
    Q_PROPERTY(bool onAcPower READ onAcPower NOTIFY batteryChanged)
    Q_PROPERTY(QString batteryIcon READ batteryIcon NOTIFY batteryChanged)

public:
    explicit PowerService(QObject *parent = nullptr);

    bool hasBattery() const { return m_hasBattery; }
    int batteryPercent() const { return m_batteryPercent; }
    bool charging() const { return m_charging; }
    bool onAcPower() const { return m_onAcPower; }
    QString batteryIcon() const;

    Q_INVOKABLE void refreshBattery();
    Q_INVOKABLE void suspend();
    Q_INVOKABLE void reboot();
    Q_INVOKABLE void powerOff();
    Q_INVOKABLE void logOut();

signals:
    void batteryChanged();
    void actionFailed(const QString &message);

private:
    void callLogin1(const QString &method);

    bool m_hasBattery = false;
    int m_batteryPercent = 100;
    bool m_charging = false;
    bool m_onAcPower = true;
    QString m_displayDevicePath = QStringLiteral("/org/freedesktop/UPower/devices/DisplayDevice");
    QTimer m_pollTimer;
};

} // namespace krane
