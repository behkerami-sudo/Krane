#include "BluetoothService.h"

#include <QDBusArgument>
#include <QDBusConnection>
#include <QDBusInterface>
#include <QDBusMessage>
#include <QDBusObjectPath>
#include <QDBusPendingCall>
#include <QDBusReply>
#include <QVariantMap>

namespace krane {

BluetoothService::BluetoothService(QObject *parent)
    : QObject(parent)
{
    m_pollTimer.setInterval(8000);
    connect(&m_pollTimer, &QTimer::timeout, this, &BluetoothService::refresh);
    refresh();
    m_pollTimer.start();
}

void BluetoothService::refresh()
{
    QDBusConnection sys = QDBusConnection::systemBus();
    if (!sys.isConnected()) return;

    QDBusMessage call = QDBusMessage::createMethodCall(
        QStringLiteral("org.bluez"),
        QStringLiteral("/"),
        QStringLiteral("org.freedesktop.DBus.ObjectManager"),
        QStringLiteral("GetManagedObjects")
    );

    QDBusMessage reply = sys.call(call, QDBus::Block, 800);
    if (reply.type() != QDBusMessage::ReplyMessage || reply.arguments().isEmpty()) {
        m_available = false;
        m_powered = false;
        m_devices.clear();
        m_connectedDeviceName.clear();
        emit stateChanged();
        emit devicesChanged();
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

        QMap<QString, QVariantMap> ifaces;
        rootArg.beginMap();
        while (!rootArg.atEnd()) {
            QString ifaceName;
            QVariantMap props;
            rootArg.beginMapEntry();
            rootArg >> ifaceName >> props;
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
            const QString alias = props.value(QStringLiteral("Alias")).toString();
            if (alias.isEmpty() && !paired) continue;

            if (connected && connectedName.isEmpty()) {
                connectedName = alias;
            }

            devices.append(QVariantMap{
                {QStringLiteral("path"), objPath.path()},
                {QStringLiteral("name"), alias.isEmpty() ? props.value(QStringLiteral("Address")).toString() : alias},
                {QStringLiteral("icon"), props.value(QStringLiteral("Icon")).toString()},
                {QStringLiteral("paired"), paired},
                {QStringLiteral("connected"), connected},
            });
        }
    }
    rootArg.endMap();

    m_available = !adapterPath.isEmpty();
    m_adapterPath = adapterPath;
    m_powered = powered;
    m_discovering = discovering;
    m_connectedDeviceName = connectedName;
    m_devices = devices;

    emit stateChanged();
    emit devicesChanged();
}

void BluetoothService::setPowered(bool on)
{
    if (!m_available || m_adapterPath.isEmpty()) return;
    QDBusInterface adapter(
        QStringLiteral("org.bluez"),
        m_adapterPath,
        QStringLiteral("org.bluez.Adapter1"),
        QDBusConnection::systemBus()
    );
    adapter.setProperty("Powered", on);
    m_powered = on;
    emit stateChanged();
    QTimer::singleShot(500, this, &BluetoothService::refresh);
}

void BluetoothService::togglePower()
{
    setPowered(!m_powered);
}

void BluetoothService::setDiscovering(bool on)
{
    if (!m_available || m_adapterPath.isEmpty() || !m_powered) return;
    QDBusInterface adapter(
        QStringLiteral("org.bluez"),
        m_adapterPath,
        QStringLiteral("org.bluez.Adapter1"),
        QDBusConnection::systemBus()
    );
    adapter.asyncCall(on ? QStringLiteral("StartDiscovery") : QStringLiteral("StopDiscovery"));
    m_discovering = on;
    emit stateChanged();
}

void BluetoothService::toggleDeviceConnection(const QString &objectPath)
{
    if (objectPath.isEmpty()) return;
    QDBusInterface dev(
        QStringLiteral("org.bluez"),
        objectPath,
        QStringLiteral("org.bluez.Device1"),
        QDBusConnection::systemBus()
    );
    const bool connected = dev.property("Connected").toBool();
    dev.asyncCall(connected ? QStringLiteral("Disconnect") : QStringLiteral("Connect"));
    QTimer::singleShot(1200, this, &BluetoothService::refresh);
}

} // namespace krane
