#include "PowerService.h"

#include <QCoreApplication>
#include <QDBusConnection>
#include <QDBusInterface>
#include <QDBusReply>
#include <QProcess>

namespace krane {

PowerService::PowerService(QObject *parent)
    : QObject(parent)
{
    m_pollTimer.setInterval(15000);
    connect(&m_pollTimer, &QTimer::timeout, this, &PowerService::refreshBattery);
    refreshBattery();
    m_pollTimer.start();
}

QString PowerService::batteryIcon() const
{
    if (!m_hasBattery) return QStringLiteral("battery-ac-adapter");
    if (m_charging) {
        if (m_batteryPercent >= 90) return QStringLiteral("battery-full-charging");
        if (m_batteryPercent >= 60) return QStringLiteral("battery-good-charging");
        if (m_batteryPercent >= 30) return QStringLiteral("battery-low-charging");
        return QStringLiteral("battery-caution-charging");
    }
    if (m_batteryPercent >= 90) return QStringLiteral("battery-full");
    if (m_batteryPercent >= 60) return QStringLiteral("battery-good");
    if (m_batteryPercent >= 30) return QStringLiteral("battery-low");
    return QStringLiteral("battery-caution");
}

void PowerService::refreshBattery()
{
    QDBusConnection sys = QDBusConnection::systemBus();
    if (!sys.isConnected()) return;

    QDBusInterface upower(
        QStringLiteral("org.freedesktop.UPower"),
        QStringLiteral("/org/freedesktop/UPower"),
        QStringLiteral("org.freedesktop.UPower"),
        sys
    );
    if (upower.isValid()) {
        m_onAcPower = !upower.property("OnBattery").toBool();
    }

    QDBusInterface dev(
        QStringLiteral("org.freedesktop.UPower"),
        m_displayDevicePath,
        QStringLiteral("org.freedesktop.UPower.Device"),
        sys
    );
    if (!dev.isValid()) {
        m_hasBattery = false;
        emit batteryChanged();
        return;
    }

    const bool present = dev.property("IsPresent").toBool();
    const uint type = dev.property("Type").toUInt(); // 2 = Battery
    m_hasBattery = present && (type == 2 || type == 0);
    m_batteryPercent = qBound(0, qRound(dev.property("Percentage").toDouble()), 100);
    const uint state = dev.property("State").toUInt();
    // UPower states: 1 = Charging, 4 = Fully charged, 5 = Pending charge
    m_charging = (state == 1 || state == 5);

    emit batteryChanged();
}

void PowerService::callLogin1(const QString &method)
{
    QDBusInterface login(
        QStringLiteral("org.freedesktop.login1"),
        QStringLiteral("/org/freedesktop/login1"),
        QStringLiteral("org.freedesktop.login1.Manager"),
        QDBusConnection::systemBus()
    );
    if (!login.isValid()) {
        emit actionFailed(QStringLiteral("systemd-logind D-Bus service unavailable"));
        return;
    }
    const QDBusReply<void> reply = login.call(method, true);
    if (!reply.isValid()) {
        emit actionFailed(reply.error().message());
    }
}

void PowerService::suspend() { callLogin1(QStringLiteral("Suspend")); }
void PowerService::reboot() { callLogin1(QStringLiteral("Reboot")); }
void PowerService::powerOff() { callLogin1(QStringLiteral("PowerOff")); }

void PowerService::logOut()
{
    // Prefer LXQt session exit, fallback to Openbox exit
    if (!QProcess::startDetached(QStringLiteral("lxqt-leave"), {QStringLiteral("--logout")})) {
        if (!QProcess::startDetached(QStringLiteral("openbox"), {QStringLiteral("--exit")})) {
            QCoreApplication::quit();
        }
    }
}

} // namespace krane
