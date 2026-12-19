#include "NetworkService.h"

#include <QDBusConnection>
#include <QDBusInterface>
#include <QDBusMessage>
#include <QDBusMetaType>
#include <QDBusObjectPath>
#include <QDBusPendingCallWatcher>
#include <QDBusReply>
#include <QDBusVariant>
#include <QSet>
#include <QUuid>
#include <QVariantMap>
#include <algorithm>

namespace krane {

namespace {
using NmConnectionMap = QMap<QString, QVariantMap>;
}

NetworkService::NetworkService(QObject *parent)
    : QObject(parent)
{
    qDBusRegisterMetaType<NmConnectionMap>();

    m_refreshTimer.setSingleShot(true);
    m_refreshTimer.setInterval(250);
    connect(&m_refreshTimer, &QTimer::timeout, this, &NetworkService::refresh);

    // Slow fallback poll (30s) for AP signal strength updates; state transitions arrive via D-Bus signals.
    m_pollTimer.setInterval(30000);
    connect(&m_pollTimer, &QTimer::timeout, this, &NetworkService::refresh);

    subscribeSignals();
    refresh();
    m_pollTimer.start();
}

void NetworkService::setError(const QString &msg)
{
    if (m_lastError == msg) return;
    m_lastError = msg;
    emit errorChanged();
}

void NetworkService::clearError()
{
    setError(QString());
}

void NetworkService::subscribeSignals()
{
    if (m_signalsConnected) return;
    QDBusConnection sys = QDBusConnection::systemBus();
    if (!sys.isConnected()) return;

    sys.connect(
        QStringLiteral("org.freedesktop.NetworkManager"),
        QStringLiteral("/org/freedesktop/NetworkManager"),
        QStringLiteral("org.freedesktop.DBus.Properties"),
        QStringLiteral("PropertiesChanged"),
        this,
        SLOT(onNmPropertiesChanged(QString,QVariantMap,QStringList))
    );
    sys.connect(
        QStringLiteral("org.freedesktop.NetworkManager"),
        QStringLiteral("/org/freedesktop/NetworkManager"),
        QStringLiteral("org.freedesktop.NetworkManager"),
        QStringLiteral("StateChanged"),
        this,
        SLOT(onNmStateChanged(uint))
    );
    sys.connect(
        QStringLiteral("org.freedesktop.NetworkManager"),
        QStringLiteral("/org/freedesktop/NetworkManager"),
        QStringLiteral("org.freedesktop.NetworkManager"),
        QStringLiteral("DeviceAdded"),
        this,
        SLOT(scheduleRefresh())
    );
    sys.connect(
        QStringLiteral("org.freedesktop.NetworkManager"),
        QStringLiteral("/org/freedesktop/NetworkManager"),
        QStringLiteral("org.freedesktop.NetworkManager"),
        QStringLiteral("DeviceRemoved"),
        this,
        SLOT(scheduleRefresh())
    );
    m_signalsConnected = true;
}

void NetworkService::scheduleRefresh()
{
    if (!m_refreshTimer.isActive()) {
        m_refreshTimer.start();
    }
}

void NetworkService::onNmPropertiesChanged(const QString &interface, const QVariantMap &changed, const QStringList &)
{
    if (interface != QStringLiteral("org.freedesktop.NetworkManager")) return;
    if (changed.contains(QStringLiteral("WirelessEnabled")) ||
        changed.contains(QStringLiteral("PrimaryConnection")) ||
        changed.contains(QStringLiteral("State")) ||
        changed.contains(QStringLiteral("ActiveConnections"))) {
        scheduleRefresh();
    }
}

void NetworkService::onNmStateChanged(uint)
{
    scheduleRefresh();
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
        if (m_available || m_connected || m_activeName != QStringLiteral("Unavailable")) {
            m_available = false;
            m_connected = false;
            m_connecting = false;
            m_activeName = QStringLiteral("Unavailable");
            emit stateChanged();
        }
        return;
    }

    const bool oldAvail = m_available;
    const bool oldWifi = m_wifiEnabled;
    const bool oldConn = m_connected;
    const bool oldConnecting = m_connecting;
    const QString oldName = m_activeName;
    const QString oldType = m_connectionType;
    const int oldSig = m_signalStrength;

    m_available = true;
    m_wifiEnabled = nm.property("WirelessEnabled").toBool();

    const uint state = nm.property("State").toUInt();
    // NM_STATE_CONNECTING = 40, CONNECTED_LOCAL = 50, SITE = 60, GLOBAL = 70
    m_connecting = (state == 40);
    m_connected = (state >= 50);

    m_activeName.clear();
    m_activeApPath.clear();
    m_connectionType = m_connected ? QStringLiteral("network") : QStringLiteral("offline");
    m_signalStrength = 0;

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
                    m_activeApPath = apPath.path();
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

    if (m_available != oldAvail || m_wifiEnabled != oldWifi || m_connected != oldConn ||
        m_connecting != oldConnecting || m_activeName != oldName ||
        m_connectionType != oldType || m_signalStrength != oldSig) {
        emit stateChanged();
    }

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
        const bool isActive = (ssid == m_activeName && m_connectionType == QStringLiteral("wifi"));

        list.append(QVariantMap{
            {QStringLiteral("ssid"), ssid},
            {QStringLiteral("apPath"), apPath.path()},
            {QStringLiteral("strength"), strength},
            {QStringLiteral("secured"), secured},
            {QStringLiteral("active"), isActive},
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

    if (list != m_wifiNetworks) {
        m_wifiNetworks = list;
        emit wifiNetworksChanged();
    }
}

void NetworkService::setWifiEnabled(bool enabled)
{
    if (!m_available) {
        setError(QStringLiteral("NetworkManager D-Bus service unavailable"));
        return;
    }
    QDBusMessage msg = QDBusMessage::createMethodCall(
        QStringLiteral("org.freedesktop.NetworkManager"),
        QStringLiteral("/org/freedesktop/NetworkManager"),
        QStringLiteral("org.freedesktop.DBus.Properties"),
        QStringLiteral("Set")
    );
    msg << QStringLiteral("org.freedesktop.NetworkManager")
        << QStringLiteral("WirelessEnabled")
        << QVariant::fromValue(QDBusVariant(enabled));

    auto *watcher = new QDBusPendingCallWatcher(QDBusConnection::systemBus().asyncCall(msg), this);
    connect(watcher, &QDBusPendingCallWatcher::finished, this, [this, watcher, enabled]() {
        if (watcher->isError()) {
            setError(QStringLiteral("Wi-Fi toggle failed: %1").arg(watcher->error().message()));
        } else {
            m_wifiEnabled = enabled;
            setError(QString());
            emit stateChanged();
        }
        watcher->deleteLater();
        scheduleRefresh();
    });
}

void NetworkService::toggleWifi()
{
    setWifiEnabled(!m_wifiEnabled);
}

void NetworkService::scanWifi()
{
    if (!m_available) {
        setError(QStringLiteral("NetworkManager unavailable"));
        return;
    }
    if (!m_wifiEnabled || m_wifiDevicePath.isEmpty()) return;

    m_scanning = true;
    emit scanningChanged();

    QDBusInterface wireless(
        QStringLiteral("org.freedesktop.NetworkManager"),
        m_wifiDevicePath,
        QStringLiteral("org.freedesktop.NetworkManager.Device.Wireless"),
        QDBusConnection::systemBus()
    );
    auto *watcher = new QDBusPendingCallWatcher(wireless.asyncCall(QStringLiteral("RequestScan"), QVariantMap{}), this);
    connect(watcher, &QDBusPendingCallWatcher::finished, this, [this, watcher]() {
        if (watcher->isError()) {
            // Rate-limit message from NM is benign if scan ran moments ago
            const QString err = watcher->error().message();
            if (!err.contains(QStringLiteral("too soon"), Qt::CaseInsensitive) &&
                !err.contains(QStringLiteral("not allowed"), Qt::CaseInsensitive)) {
                setError(err);
            }
        }
        watcher->deleteLater();
        QTimer::singleShot(2000, this, [this]() {
            m_scanning = false;
            emit scanningChanged();
            refresh();
        });
    });
}

QString NetworkService::findSavedConnectionPath(const QString &ssid) const
{
    QDBusInterface settings(
        QStringLiteral("org.freedesktop.NetworkManager"),
        QStringLiteral("/org/freedesktop/NetworkManager/Settings"),
        QStringLiteral("org.freedesktop.NetworkManager.Settings"),
        QDBusConnection::systemBus()
    );
    const QDBusReply<QList<QDBusObjectPath>> listReply = settings.call(QStringLiteral("ListConnections"));
    if (!listReply.isValid()) return {};

    for (const QDBusObjectPath &path : listReply.value()) {
        QDBusInterface conn(
            QStringLiteral("org.freedesktop.NetworkManager"),
            path.path(),
            QStringLiteral("org.freedesktop.NetworkManager.Settings.Connection"),
            QDBusConnection::systemBus()
        );
        const QDBusReply<NmConnectionMap> cfg = conn.call(QStringLiteral("GetSettings"));
        if (!cfg.isValid()) continue;
        const NmConnectionMap map = cfg.value();
        if (!map.contains(QStringLiteral("802-11-wireless"))) continue;
        const QVariantMap wifi = map.value(QStringLiteral("802-11-wireless"));
        if (QString::fromUtf8(wifi.value(QStringLiteral("ssid")).toByteArray()) == ssid) {
            return path.path();
        }
    }
    return {};
}

QString NetworkService::findAccessPointPath(const QString &ssid) const
{
    for (const QVariant &v : m_wifiNetworks) {
        const QVariantMap m = v.toMap();
        if (m.value(QStringLiteral("ssid")).toString() == ssid) {
            return m.value(QStringLiteral("apPath")).toString();
        }
    }
    return QStringLiteral("/");
}

void NetworkService::connectWifi(const QString &ssid, const QString &password)
{
    if (ssid.isEmpty()) return;
    if (!m_available || m_wifiDevicePath.isEmpty()) {
        setError(QStringLiteral("No Wi-Fi adapter available"));
        return;
    }

    setError(QString());
    m_connecting = true;
    emit stateChanged();

    const QString apPath = findAccessPointPath(ssid);

    // 1. If no new password was provided, prefer activating an existing saved profile over D-Bus
    if (password.isEmpty()) {
        const QString savedPath = findSavedConnectionPath(ssid);
        if (!savedPath.isEmpty()) {
            QDBusMessage actMsg = QDBusMessage::createMethodCall(
                QStringLiteral("org.freedesktop.NetworkManager"),
                QStringLiteral("/org/freedesktop/NetworkManager"),
                QStringLiteral("org.freedesktop.NetworkManager"),
                QStringLiteral("ActivateConnection")
            );
            actMsg << QVariant::fromValue(QDBusObjectPath(savedPath))
                   << QVariant::fromValue(QDBusObjectPath(m_wifiDevicePath))
                   << QVariant::fromValue(QDBusObjectPath(apPath));

            auto *watcher = new QDBusPendingCallWatcher(QDBusConnection::systemBus().asyncCall(actMsg), this);
            connect(watcher, &QDBusPendingCallWatcher::finished, this, [this, watcher]() {
                m_connecting = false;
                if (watcher->isError()) {
                    setError(QStringLiteral("Failed to connect: %1").arg(watcher->error().message()));
                }
                watcher->deleteLater();
                scheduleRefresh();
            });
            return;
        }
    }

    // 2. Connect securely via D-Bus AddAndActivateConnection (password never appears in /proc/<pid>/cmdline)
    NmConnectionMap connSettings;
    connSettings.insert(QStringLiteral("connection"), QVariantMap{
        {QStringLiteral("type"), QStringLiteral("802-11-wireless")},
        {QStringLiteral("id"), ssid},
        {QStringLiteral("uuid"), QUuid::createUuid().toString(QUuid::WithoutBraces)},
    });
    connSettings.insert(QStringLiteral("802-11-wireless"), QVariantMap{
        {QStringLiteral("ssid"), ssid.toUtf8()},
        {QStringLiteral("mode"), QStringLiteral("infrastructure")},
    });
    if (!password.isEmpty()) {
        connSettings.insert(QStringLiteral("802-11-wireless-security"), QVariantMap{
            {QStringLiteral("key-mgmt"), QStringLiteral("wpa-psk")},
            {QStringLiteral("psk"), password},
        });
    }

    QDBusMessage msg = QDBusMessage::createMethodCall(
        QStringLiteral("org.freedesktop.NetworkManager"),
        QStringLiteral("/org/freedesktop/NetworkManager"),
        QStringLiteral("org.freedesktop.NetworkManager"),
        QStringLiteral("AddAndActivateConnection")
    );
    msg << QVariant::fromValue(connSettings)
        << QVariant::fromValue(QDBusObjectPath(m_wifiDevicePath))
        << QVariant::fromValue(QDBusObjectPath(apPath));

    auto *watcher = new QDBusPendingCallWatcher(QDBusConnection::systemBus().asyncCall(msg), this);
    connect(watcher, &QDBusPendingCallWatcher::finished, this, [this, watcher]() {
        m_connecting = false;
        if (watcher->isError()) {
            setError(QStringLiteral("Wi-Fi connection failed: %1").arg(watcher->error().message()));
        }
        watcher->deleteLater();
        scheduleRefresh();
    });
}

void NetworkService::disconnectWifi()
{
    if (!m_available || m_wifiDevicePath.isEmpty()) {
        setError(QStringLiteral("No Wi-Fi device to disconnect"));
        return;
    }

    // Disconnect only the Wi-Fi connection without disabling the Wi-Fi radio!
    QDBusInterface dev(
        QStringLiteral("org.freedesktop.NetworkManager"),
        m_wifiDevicePath,
        QStringLiteral("org.freedesktop.NetworkManager.Device"),
        QDBusConnection::systemBus()
    );
    auto *watcher = new QDBusPendingCallWatcher(dev.asyncCall(QStringLiteral("Disconnect")), this);
    connect(watcher, &QDBusPendingCallWatcher::finished, this, [this, watcher]() {
        if (watcher->isError()) {
            setError(QStringLiteral("Failed to disconnect Wi-Fi: %1").arg(watcher->error().message()));
        } else {
            setError(QString());
        }
        watcher->deleteLater();
        scheduleRefresh();
    });
}

} // namespace krane
