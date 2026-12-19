#include "BluetoothService.h"

#include <QDBusArgument>
#include <QDBusConnection>
#include <QDBusInterface>
#include <QDBusMessage>
#include <QDBusObjectPath>
#include <QDBusPendingCallWatcher>
#include <QDBusVariant>
#include <QVariantMap>

namespace krane {

namespace {
using BluezInterfaceMap = QMap<QString, QVariantMap>;
}

BluetoothService::BluetoothService(QObject *parent)
    : QObject(parent)
{

    m_refreshTimer.setSingleShot(true);
    m_refreshTimer.setInterval(250);
    connect(&m_refreshTimer, &QTimer::timeout, this, &BluetoothService::refresh);

    // Relaxed fallback poll (30s); live changes arrive via BlueZ D-Bus signals.
    m_pollTimer.setInterval(30000);
    connect(&m_pollTimer, &QTimer::timeout, this, &BluetoothService::refresh);

    subscribeSignals();
    refresh();
    m_pollTimer.start();
}

void BluetoothService::setError(const QString &msg)
{
    if (m_lastError == msg) return;
    m_lastError = msg;
    emit errorChanged();
}

void BluetoothService::clearError()
{
    setError(QString());
}

void BluetoothService::subscribeSignals()
{
    if (m_signalsConnected) return;
    QDBusConnection sys = QDBusConnection::systemBus();
    if (!sys.isConnected()) return;

    sys.connect(
        QStringLiteral("org.bluez"),
        QStringLiteral("/"),
        QStringLiteral("org.freedesktop.DBus.ObjectManager"),
        QStringLiteral("InterfacesAdded"),
        this,
        SLOT(scheduleRefresh())
    );
    sys.connect(
        QStringLiteral("org.bluez"),
        QStringLiteral("/"),
        QStringLiteral("org.freedesktop.DBus.ObjectManager"),
        QStringLiteral("InterfacesRemoved"),
        this,
        SLOT(scheduleRefresh())
    );
    sys.connect(
        QStringLiteral("org.bluez"),
        QString(),
        QStringLiteral("org.freedesktop.DBus.Properties"),
        QStringLiteral("PropertiesChanged"),
        this,
        SLOT(onBluezPropertiesChanged(QString,QVariantMap,QStringList))
    );
    m_signalsConnected = true;
}

void BluetoothService::scheduleRefresh()
{
    if (!m_refreshTimer.isActive()) {
        m_refreshTimer.start();
    }
}

void BluetoothService::onBluezPropertiesChanged(const QString &interface, const QVariantMap &, const QStringList &)
{
    if (interface == QStringLiteral("org.bluez.Adapter1") ||
        interface == QStringLiteral("org.bluez.Device1")) {
        scheduleRefresh();
    }
}

void BluetoothService::refresh()
{
    QDBusConnection sys = QDBusConnection::systemBus();
    if (!sys.isConnected()) {
        m_available = false;
        emit stateChanged();
        return;
    }

    QDBusMessage call = QDBusMessage::createMethodCall(
        QStringLiteral("org.bluez"),
        QStringLiteral("/"),
        QStringLiteral("org.freedesktop.DBus.ObjectManager"),
        QStringLiteral("GetManagedObjects")
    );

    auto *watcher = new QDBusPendingCallWatcher(sys.asyncCall(call), this);
    connect(watcher, &QDBusPendingCallWatcher::finished, this, [this, watcher]() {
        const QDBusMessage reply = watcher->reply();
        watcher->deleteLater();

        if (reply.type() != QDBusMessage::ReplyMessage || reply.arguments().isEmpty()) {
            if (m_available || !m_devices.isEmpty()) {
                m_available = false;
                m_powered = false;
                m_discovering = false;
                m_adapterPath.clear();
                m_connectedDeviceName.clear();
                m_devices.clear();
                emit stateChanged();
                emit devicesChanged();
            }
            return;
        }

        const QDBusArgument rootArg = reply.arguments().first().value<QDBusArgument>();
        QString adapterPath;
        bool powered = false;
        bool discovering = false;
        QString connectedName;
        QVariantList devices;

        rootArg.beginMap();
        while (!rootArg.atEnd()) {
            QDBusObjectPath objPath;
            rootArg.beginMapEntry();
            rootArg >> objPath;

            BluezInterfaceMap ifaces;
            rootArg.beginMap();
            while (!rootArg.atEnd()) {
                QString ifaceName;
                QVariantMap props;
                rootArg.beginMapEntry();
                rootArg >> ifaceName;
                props = qdbus_cast<QVariantMap>(rootArg);
                rootArg.endMapEntry();
                ifaces.insert(ifaceName, props);
            }
            rootArg.endMap();
            rootArg.endMapEntry();

            if (ifaces.contains(QStringLiteral("org.bluez.Adapter1")) && adapterPath.isEmpty()) {
                const QVariantMap props = ifaces.value(QStringLiteral("org.bluez.Adapter1"));
                adapterPath = objPath.path();
                powered = props.value(QStringLiteral("Powered")).toBool();
                discovering = props.value(QStringLiteral("Discovering")).toBool();
            }

            if (ifaces.contains(QStringLiteral("org.bluez.Device1"))) {
                const QVariantMap props = ifaces.value(QStringLiteral("org.bluez.Device1"));
                const bool paired = props.value(QStringLiteral("Paired")).toBool();
                const bool connected = props.value(QStringLiteral("Connected")).toBool();
                const QString alias = props.value(QStringLiteral("Alias")).toString().trimmed();
                const QString address = props.value(QStringLiteral("Address")).toString();
                if (alias.isEmpty() && !paired) continue;

                const QString displayName = alias.isEmpty() ? address : alias;
                if (connected && connectedName.isEmpty()) {
                    connectedName = displayName;
                }

                devices.append(QVariantMap{
                    {QStringLiteral("path"), objPath.path()},
                    {QStringLiteral("name"), displayName},
                    {QStringLiteral("address"), address},
                    {QStringLiteral("icon"), props.value(QStringLiteral("Icon")).toString()},
                    {QStringLiteral("paired"), paired},
                    {QStringLiteral("connected"), connected},
                });
            }
        }
        rootArg.endMap();

        const bool stateDirty = (m_available != !adapterPath.isEmpty()) ||
            (m_adapterPath != adapterPath) ||
            (m_powered != powered) ||
            (m_discovering != discovering) ||
            (m_connectedDeviceName != connectedName);

        m_available = !adapterPath.isEmpty();
        m_adapterPath = adapterPath;
        m_powered = powered;
        m_discovering = discovering;
        m_connectedDeviceName = connectedName;

        if (stateDirty) {
            emit stateChanged();
        }
        if (devices != m_devices) {
            m_devices = devices;
            emit devicesChanged();
        }
    });
}

void BluetoothService::setPowered(bool on)
{
    if (!m_available || m_adapterPath.isEmpty()) {
        setError(QStringLiteral("Bluetooth adapter unavailable"));
        return;
    }
    setError(QString());
    QDBusMessage msg = QDBusMessage::createMethodCall(
        QStringLiteral("org.bluez"),
        m_adapterPath,
        QStringLiteral("org.freedesktop.DBus.Properties"),
        QStringLiteral("Set")
    );
    msg << QStringLiteral("org.bluez.Adapter1")
        << QStringLiteral("Powered")
        << QVariant::fromValue(QDBusVariant(on));

    auto *watcher = new QDBusPendingCallWatcher(QDBusConnection::systemBus().asyncCall(msg), this);
    connect(watcher, &QDBusPendingCallWatcher::finished, this, [this, watcher, on]() {
        if (watcher->isError()) {
            setError(QStringLiteral("Bluetooth power error: %1").arg(watcher->error().message()));
        } else {
            m_powered = on;
            emit stateChanged();
        }
        watcher->deleteLater();
        scheduleRefresh();
    });
}

void BluetoothService::togglePower()
{
    setPowered(!m_powered);
}

void BluetoothService::setDiscovering(bool on)
{
    if (!m_available || m_adapterPath.isEmpty()) {
        setError(QStringLiteral("Bluetooth adapter unavailable"));
        return;
    }
    if (!m_powered) {
        setError(QStringLiteral("Turn on Bluetooth before scanning"));
        return;
    }
    setError(QString());
    QDBusInterface adapter(
        QStringLiteral("org.bluez"),
        m_adapterPath,
        QStringLiteral("org.bluez.Adapter1"),
        QDBusConnection::systemBus()
    );
    auto *watcher = new QDBusPendingCallWatcher(
        adapter.asyncCall(on ? QStringLiteral("StartDiscovery") : QStringLiteral("StopDiscovery")),
        this
    );
    connect(watcher, &QDBusPendingCallWatcher::finished, this, [this, watcher, on]() {
        if (watcher->isError()) {
            setError(QStringLiteral("Bluetooth scan error: %1").arg(watcher->error().message()));
        } else {
            m_discovering = on;
            emit stateChanged();
        }
        watcher->deleteLater();
    });
}

void BluetoothService::pairAndConnect(const QString &objectPath)
{
    if (objectPath.isEmpty()) return;
    setError(QString());

    QDBusInterface dev(
        QStringLiteral("org.bluez"),
        objectPath,
        QStringLiteral("org.bluez.Device1"),
        QDBusConnection::systemBus()
    );

    auto *pairWatcher = new QDBusPendingCallWatcher(dev.asyncCall(QStringLiteral("Pair")), this);
    connect(pairWatcher, &QDBusPendingCallWatcher::finished, this, [this, pairWatcher, objectPath]() {
        const bool alreadyPaired = pairWatcher->isError() &&
            pairWatcher->error().message().contains(QStringLiteral("AlreadyExists"), Qt::CaseInsensitive);
        if (pairWatcher->isError() && !alreadyPaired) {
            setError(QStringLiteral("Pairing failed: %1").arg(pairWatcher->error().message()));
            pairWatcher->deleteLater();
            scheduleRefresh();
            return;
        }
        pairWatcher->deleteLater();

        // Mark trusted and initiate connection
        QDBusMessage trustMsg = QDBusMessage::createMethodCall(
            QStringLiteral("org.bluez"),
            objectPath,
            QStringLiteral("org.freedesktop.DBus.Properties"),
            QStringLiteral("Set")
        );
        trustMsg << QStringLiteral("org.bluez.Device1")
                 << QStringLiteral("Trusted")
                 << QVariant::fromValue(QDBusVariant(true));
        QDBusConnection::systemBus().asyncCall(trustMsg);

        QDBusInterface devConn(
            QStringLiteral("org.bluez"),
            objectPath,
            QStringLiteral("org.bluez.Device1"),
            QDBusConnection::systemBus()
        );
        auto *connWatcher = new QDBusPendingCallWatcher(devConn.asyncCall(QStringLiteral("Connect")), this);
        connect(connWatcher, &QDBusPendingCallWatcher::finished, this, [this, connWatcher]() {
            if (connWatcher->isError()) {
                setError(QStringLiteral("Connection failed: %1").arg(connWatcher->error().message()));
            }
            connWatcher->deleteLater();
            scheduleRefresh();
        });
    });
}

void BluetoothService::toggleDeviceConnection(const QString &objectPath)
{
    if (objectPath.isEmpty()) return;
    setError(QString());

    bool isConnected = false;
    bool isPaired = false;
    for (const QVariant &v : m_devices) {
        const QVariantMap m = v.toMap();
        if (m.value(QStringLiteral("path")).toString() == objectPath) {
            isConnected = m.value(QStringLiteral("connected")).toBool();
            isPaired = m.value(QStringLiteral("paired")).toBool();
            break;
        }
    }

    if (!isConnected && !isPaired) {
        pairAndConnect(objectPath);
        return;
    }

    QDBusInterface dev(
        QStringLiteral("org.bluez"),
        objectPath,
        QStringLiteral("org.bluez.Device1"),
        QDBusConnection::systemBus()
    );
    auto *watcher = new QDBusPendingCallWatcher(
        dev.asyncCall(isConnected ? QStringLiteral("Disconnect") : QStringLiteral("Connect")),
        this
    );
    connect(watcher, &QDBusPendingCallWatcher::finished, this, [this, watcher]() {
        if (watcher->isError()) {
            setError(QStringLiteral("Bluetooth error: %1").arg(watcher->error().message()));
        }
        watcher->deleteLater();
        scheduleRefresh();
    });
}

} // namespace krane
