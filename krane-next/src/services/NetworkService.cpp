#include "NetworkService.h"

#include <QDBusConnection>
#include <QDBusInterface>
#include <QDBusObjectPath>
#include <QDBusReply>
#include <QProcess>
#include <QSet>
#include <QVariantMap>
#include <algorithm>

namespace krane {

NetworkService::NetworkService(QObject *parent)
    : QObject(parent)
{
    m_pollTimer.setInterval(8000);
    connect(&m_pollTimer, &QTimer::timeout, this, &NetworkService::refresh);
    refresh();
    m_pollTimer.start();
}

QString NetworkService::statusIcon() const
{
    if (!m_connected) return QStringLiteral("network-wireless-offline");
    if (m_connectionType == QStringLiteral("ethernet")) return QStringLiteral("network-wired");
    if (m_signalStrength >= 75) return QStringLiteral("network-wireless-signal-excellent");
    if (m_signalStrength >= 50) return QStringLiteral("network-wireless-signal-good");
    if (m_signalStrength >= 25) return QStringLiteral("network-wireless-signal-ok");
    return QStringLiteral("network-wireless-signal-weak");
}

void NetworkService::refresh()
{
    QDBusConnection sys = QDBusConnection::systemBus();
    QDBusInterface nm(
        QStringLiteral("org.freedesktop.NetworkManager"),
        QStringLiteral("/org/freedesktop/NetworkManager"),
        QStringLiteral("org.freedesktop.NetworkManager"),
        sys
    );

    if (!nm.isValid()) {
        m_available = false;
        m_connected = false;
        m_activeName = QStringLiteral("Unavailable");
        emit stateChanged();
        return;
    }

    m_available = true;
    m_wifiEnabled = nm.property("WirelessEnabled").toBool();

    const uint state = nm.property("State").toUInt();
    // NM_STATE_CONNECTED_GLOBAL = 70, LOCAL = 50, SITE = 60
    m_connected = (state >= 50);

    m_activeName.clear();
    m_connectionType = m_connected ? QStringLiteral("network") : QStringLiteral("offline");
    m_signalStrength = 0;

    // Inspect primary connection
    const QDBusObjectPath primaryPath = nm.property("PrimaryConnection").value<QDBusObjectPath>();
    if (!primaryPath.path().isEmpty() && primaryPath.path() != QStringLiteral("/")) {
        QDBusInterface active(
            QStringLiteral("org.freedesktop.NetworkManager"),
            primaryPath.path(),
            QStringLiteral("org.freedesktop.NetworkManager.Connection.Active"),
            sys
        );
        if (active.isValid()) {
            m_activeName = active.property("Id").toString();
            const QString type = active.property("Type").toString();
            if (type.contains(QStringLiteral("wireless"))) m_connectionType = QStringLiteral("wifi");
            else if (type.contains(QStringLiteral("ethernet"))) m_connectionType = QStringLiteral("ethernet");
        }
    }

    // Locate first Wi-Fi device for scanning and active signal strength
    m_wifiDevicePath.clear();
    const QDBusReply<QList<QDBusObjectPath>> devReply = nm.call(QStringLiteral("GetDevices"));
    if (devReply.isValid()) {
        for (const QDBusObjectPath &path : devReply.value()) {
            QDBusInterface dev(
                QStringLiteral("org.freedesktop.NetworkManager"),
                path.path(),
                QStringLiteral("org.freedesktop.NetworkManager.Device"),
                sys
            );
            if (dev.property("DeviceType").toUInt() == 2) { // NM_DEVICE_TYPE_WIFI
                m_wifiDevicePath = path.path();
                QDBusInterface wireless(
                    QStringLiteral("org.freedesktop.NetworkManager"),
                    m_wifiDevicePath,
                    QStringLiteral("org.freedesktop.NetworkManager.Device.Wireless"),
                    sys
                );
                const QDBusObjectPath apPath = wireless.property("ActiveAccessPoint").value<QDBusObjectPath>();
                if (!apPath.path().isEmpty() && apPath.path() != QStringLiteral("/")) {
                    QDBusInterface ap(
                        QStringLiteral("org.freedesktop.NetworkManager"),
                        apPath.path(),
                        QStringLiteral("org.freedesktop.NetworkManager.AccessPoint"),
                        sys
                    );
                    if (ap.isValid()) {
                        m_signalStrength = ap.property("Strength").toInt();
                        if (m_activeName.isEmpty()) {
                            m_activeName = QString::fromUtf8(ap.property("Ssid").toByteArray());
                        }
                    }
                }
                break;
            }
        }
    }

    emit stateChanged();
    if (m_wifiEnabled && !m_wifiDevicePath.isEmpty()) {
        refreshWifiList();
    } else if (!m_wifiNetworks.isEmpty()) {
        m_wifiNetworks.clear();
        emit wifiNetworksChanged();
    }
}

void NetworkService::refreshWifiList()
{
    if (m_wifiDevicePath.isEmpty()) return;
    QDBusInterface wireless(
        QStringLiteral("org.freedesktop.NetworkManager"),
        m_wifiDevicePath,
        QStringLiteral("org.freedesktop.NetworkManager.Device.Wireless"),
        QDBusConnection::systemBus()
    );
    const QDBusReply<QList<QDBusObjectPath>> aps = wireless.call(QStringLiteral("GetAllAccessPoints"));
    if (!aps.isValid()) return;

    QVariantList list;
    QSet<QString> seen;

    for (const QDBusObjectPath &apPath : aps.value()) {
        QDBusInterface ap(
            QStringLiteral("org.freedesktop.NetworkManager"),
            apPath.path(),
            QStringLiteral("org.freedesktop.NetworkManager.AccessPoint"),
            QDBusConnection::systemBus()
        );
        if (!ap.isValid()) continue;
        const QString ssid = QString::fromUtf8(ap.property("Ssid").toByteArray()).trimmed();
        if (ssid.isEmpty() || seen.contains(ssid)) continue;
        seen.insert(ssid);

        const int strength = ap.property("Strength").toInt();
        const uint flags = ap.property("Flags").toUInt();
        const uint wpaFlags = ap.property("WpaFlags").toUInt();
        const uint rsnFlags = ap.property("RsnFlags").toUInt();
        const bool secured = (flags != 0 || wpaFlags != 0 || rsnFlags != 0);

        list.append(QVariantMap{
            {QStringLiteral("ssid"), ssid},
            {QStringLiteral("strength"), strength},
            {QStringLiteral("secured"), secured},
            {QStringLiteral("active"), ssid == m_activeName && m_connectionType == QStringLiteral("wifi")},
        });
    }

    std::sort(list.begin(), list.end(), [](const QVariant &a, const QVariant &b) {
        const QVariantMap ma = a.toMap();
        const QVariantMap mb = b.toMap();
        if (ma.value(QStringLiteral("active")).toBool() != mb.value(QStringLiteral("active")).toBool()) {
            return ma.value(QStringLiteral("active")).toBool();
        }
        return ma.value(QStringLiteral("strength")).toInt() > mb.value(QStringLiteral("strength")).toInt();
    });

    m_wifiNetworks = list;
    emit wifiNetworksChanged();
}

void NetworkService::setWifiEnabled(bool enabled)
{
    if (!m_available) return;
    QDBusInterface nm(
        QStringLiteral("org.freedesktop.NetworkManager"),
        QStringLiteral("/org/freedesktop/NetworkManager"),
        QStringLiteral("org.freedesktop.NetworkManager"),
        QDBusConnection::systemBus()
    );
    nm.setProperty("WirelessEnabled", enabled);
    m_wifiEnabled = enabled;
    emit stateChanged();
    QTimer::singleShot(600, this, &NetworkService::refresh);
}

void NetworkService::toggleWifi()
{
    setWifiEnabled(!m_wifiEnabled);
}

void NetworkService::scanWifi()
{
    if (!m_available || !m_wifiEnabled || m_wifiDevicePath.isEmpty()) return;
    m_scanning = true;
    emit scanningChanged();

    QDBusInterface wireless(
        QStringLiteral("org.freedesktop.NetworkManager"),
        m_wifiDevicePath,
        QStringLiteral("org.freedesktop.NetworkManager.Device.Wireless"),
        QDBusConnection::systemBus()
    );
    wireless.call(QStringLiteral("RequestScan"), QVariantMap{});

    QTimer::singleShot(2500, this, [this]() {
        m_scanning = false;
        emit scanningChanged();
        refresh();
    });
}

void NetworkService::connectWifi(const QString &ssid, const QString &password)
{
    if (ssid.isEmpty()) return;
    m_lastError.clear();
    emit errorChanged();

    QStringList args = {QStringLiteral("device"), QStringLiteral("wifi"), QStringLiteral("connect"), ssid};
    if (!password.isEmpty()) {
        args << QStringLiteral("password") << password;
    }

    auto *proc = new QProcess(this);
    connect(proc, QOverload<int, QProcess::ExitStatus>::of(&QProcess::finished),
            this, [this, proc](int exitCode, QProcess::ExitStatus) {
        if (exitCode != 0) {
            m_lastError = QString::fromUtf8(proc->readAllStandardError()).trimmed();
            if (m_lastError.isEmpty()) {
                m_lastError = QStringLiteral("Failed to connect to Wi-Fi network");
            }
            emit errorChanged();
        }
        proc->deleteLater();
        QTimer::singleShot(500, this, &NetworkService::refresh);
    });
    proc->start(QStringLiteral("nmcli"), args);
}

void NetworkService::disconnectWifi()
{
    QProcess::startDetached(QStringLiteral("nmcli"), {QStringLiteral("radio"), QStringLiteral("wifi"), QStringLiteral("off")});
    QTimer::singleShot(500, this, &NetworkService::refresh);
}

} // namespace krane
