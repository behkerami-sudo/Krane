#include "PowerService.h"

#include <QCoreApplication>
#include <QDBusConnection>
#include <QDBusInterface>
#include <QDBusPendingCallWatcher>
#include <QDBusReply>
#include <QDir>
#include <QFile>
#include <QProcess>
#include <QStandardPaths>

namespace krane {

PowerService::PowerService(QObject *parent)
    : QObject(parent)
{
    probeCapabilities();
    subscribeSignals();

    // Relaxed fallback poll (60s); live updates arrive via UPower PropertiesChanged.
    m_pollTimer.setInterval(60000);
    connect(&m_pollTimer, &QTimer::timeout, this, &PowerService::refreshBattery);
    refreshBattery();
    m_pollTimer.start();
}

void PowerService::subscribeSignals()
{
    QDBusConnection sys = QDBusConnection::systemBus();
    if (!sys.isConnected()) return;

    sys.connect(
        QStringLiteral("org.freedesktop.UPower"),
        m_displayDevicePath,
        QStringLiteral("org.freedesktop.DBus.Properties"),
        QStringLiteral("PropertiesChanged"),
        this,
        SLOT(onUPowerPropertiesChanged(QString,QVariantMap,QStringList))
    );
    sys.connect(
        QStringLiteral("org.freedesktop.UPower"),
        QStringLiteral("/org/freedesktop/UPower"),
        QStringLiteral("org.freedesktop.DBus.Properties"),
        QStringLiteral("PropertiesChanged"),
        this,
        SLOT(onUPowerPropertiesChanged(QString,QVariantMap,QStringList))
    );
}

void PowerService::onUPowerPropertiesChanged(const QString &interface, const QVariantMap &, const QStringList &)
{
    if (interface == QStringLiteral("org.freedesktop.UPower.Device") ||
        interface == QStringLiteral("org.freedesktop.UPower")) {
        refreshBattery();
    }
}

void PowerService::probeCapabilities()
{
    QDBusInterface login(
        QStringLiteral("org.freedesktop.login1"),
        QStringLiteral("/org/freedesktop/login1"),
        QStringLiteral("org.freedesktop.login1.Manager"),
        QDBusConnection::systemBus()
    );
    if (!login.isValid()) return;
    const QDBusReply<QString> rep = login.call(QStringLiteral("CanSuspend"));
    if (rep.isValid()) {
        m_canSuspend = (rep.value() == QStringLiteral("yes") || rep.value() == QStringLiteral("challenge"));
    }
}

QString PowerService::formatSeconds(qint64 seconds)
{
    if (seconds <= 60) return {};
    const qint64 hours = seconds / 3600;
    const qint64 mins = (seconds % 3600) / 60;
    if (hours > 0) return QStringLiteral("%1h %2m").arg(hours).arg(mins);
    return QStringLiteral("%1m").arg(mins);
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

bool PowerService::readSysfsBatteryFallback()
{
    QDir psDir(QStringLiteral("/sys/class/power_supply"));
    if (!psDir.exists()) return false;
    const QStringList entries = psDir.entryList({QStringLiteral("BAT*"), QStringLiteral("sbs-*")}, QDir::Dirs, QDir::Name);
    if (entries.isEmpty()) return false;

    const QString base = psDir.filePath(entries.first());
    QFile capFile(base + QStringLiteral("/capacity"));
    if (!capFile.open(QIODevice::ReadOnly | QIODevice::Text)) return false;
    bool ok = false;
    const int pct = QString::fromLatin1(capFile.readAll()).trimmed().toInt(&ok);
    if (!ok) return false;

    QString status;
    QFile stFile(base + QStringLiteral("/status"));
    if (stFile.open(QIODevice::ReadOnly | QIODevice::Text)) {
        status = QString::fromLatin1(stFile.readAll()).trimmed();
    }

    m_hasBattery = true;
    m_batteryPercent = qBound(0, pct, 100);
    m_charging = (status.compare(QStringLiteral("Charging"), Qt::CaseInsensitive) == 0);
    m_onAcPower = m_charging || (status.compare(QStringLiteral("Full"), Qt::CaseInsensitive) == 0);
    m_timeText.clear();
    return true;
}

void PowerService::refreshBattery()
{
    const bool oldHas = m_hasBattery;
    const int oldPct = m_batteryPercent;
    const bool oldChg = m_charging;
    const bool oldAc = m_onAcPower;
    const QString oldTime = m_timeText;

    bool gotUpower = false;
    QDBusConnection sys = QDBusConnection::systemBus();
    if (sys.isConnected()) {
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
        if (dev.isValid()) {
            gotUpower = true;
            const bool present = dev.property("IsPresent").toBool();
            const uint type = dev.property("Type").toUInt(); // 2 = Battery
            m_hasBattery = present && (type == 2 || type == 0);
            m_batteryPercent = qBound(0, qRound(dev.property("Percentage").toDouble()), 100);
            const uint state = dev.property("State").toUInt();
            m_charging = (state == 1 || state == 5);
            if (m_charging) {
                const qint64 secs = dev.property("TimeToFull").toLongLong();
                const QString fmt = formatSeconds(secs);
                m_timeText = fmt.isEmpty() ? QStringLiteral("Charging") : QStringLiteral("%1 to full").arg(fmt);
            } else if (state == 4) {
                m_timeText = QStringLiteral("Full");
            } else {
                const qint64 secs = dev.property("TimeToEmpty").toLongLong();
                const QString fmt = formatSeconds(secs);
                m_timeText = fmt.isEmpty() ? QString() : QStringLiteral("%1 left").arg(fmt);
            }
        }
    }

    if (!gotUpower) {
        readSysfsBatteryFallback();
    }

    if (m_hasBattery && !m_charging && !m_onAcPower) {
        if (m_batteryPercent <= 5 && !m_warned5) {
            m_warned5 = true;
            emit lowBatteryWarning(m_batteryPercent);
        } else if (m_batteryPercent <= 15 && !m_warned15) {
            m_warned15 = true;
            emit lowBatteryWarning(m_batteryPercent);
        }
    } else if (m_charging || m_batteryPercent > 20) {
        m_warned15 = false;
        m_warned5 = false;
    }

    if (m_hasBattery != oldHas || m_batteryPercent != oldPct ||
        m_charging != oldChg || m_onAcPower != oldAc || m_timeText != oldTime) {
        emit batteryChanged();
    }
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
    auto *watcher = new QDBusPendingCallWatcher(login.asyncCall(method, true), this);
    connect(watcher, &QDBusPendingCallWatcher::finished, this, [this, watcher, method]() {
        if (watcher->isError()) {
            emit actionFailed(QStringLiteral("%1 failed: %2").arg(method, watcher->error().message()));
        }
        watcher->deleteLater();
    });
}

void PowerService::lockScreen()
{
    if (!QStandardPaths::findExecutable(QStringLiteral("loginctl")).isEmpty()) {
        if (QProcess::startDetached(QStringLiteral("loginctl"), {QStringLiteral("lock-session")})) {
            return;
        }
    }
    if (!QStandardPaths::findExecutable(QStringLiteral("xdg-screensaver")).isEmpty()) {
        if (QProcess::startDetached(QStringLiteral("xdg-screensaver"), {QStringLiteral("lock")})) {
            return;
        }
    }
    if (!QStandardPaths::findExecutable(QStringLiteral("i3lock")).isEmpty()) {
        if (QProcess::startDetached(QStringLiteral("i3lock"), {QStringLiteral("-c"), QStringLiteral("0f172a")})) {
            return;
        }
    }
    emit actionFailed(QStringLiteral("No screen locker available (install xdg-utils or i3lock)"));
}

void PowerService::suspend() { callLogin1(QStringLiteral("Suspend")); }
void PowerService::reboot() { callLogin1(QStringLiteral("Reboot")); }
void PowerService::powerOff() { callLogin1(QStringLiteral("PowerOff")); }

void PowerService::logOut()
{
    if (!QStandardPaths::findExecutable(QStringLiteral("lxqt-leave")).isEmpty() &&
        QProcess::startDetached(QStringLiteral("lxqt-leave"), {QStringLiteral("--logout")})) {
        return;
    }
    if (!QStandardPaths::findExecutable(QStringLiteral("openbox")).isEmpty() &&
        QProcess::startDetached(QStringLiteral("openbox"), {QStringLiteral("--exit")})) {
        return;
    }
    QCoreApplication::quit();
}

} // namespace krane
