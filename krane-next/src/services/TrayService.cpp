#include "TrayService.h"

#include <QDBusConnection>
#include <QDBusInterface>
#include <QDBusMessage>
#include <QDBusPendingCall>
#include <QDBusServiceWatcher>
#include <QVariantMap>

#ifdef KRANE_HAVE_DBUSMENU_LXQT
// Hook point for optional rich DBusMenu popups via libdbusmenu-lxqt when installed on Arch Linux ARM.
#endif

namespace krane {

StatusNotifierWatcherAdaptor::StatusNotifierWatcherAdaptor(TrayService *service)
    : QDBusAbstractAdaptor(service)
    , m_service(service)
{
}

QStringList StatusNotifierWatcherAdaptor::registeredItems() const
{
    return m_service->registeredItemIds();
}

void StatusNotifierWatcherAdaptor::RegisterStatusNotifierItem(const QString &service, const QDBusMessage &message)
{
    m_service->registerItem(service, message.service());
}

void StatusNotifierWatcherAdaptor::RegisterStatusNotifierHost(const QString &service)
{
    Q_UNUSED(service)
    emit StatusNotifierHostRegistered();
}

TrayService::TrayService(QObject *parent)
    : QObject(parent)
    , m_adaptor(new StatusNotifierWatcherAdaptor(this))
{
    setupWatcher();
}

void TrayService::setupWatcher()
{
    QDBusConnection bus = QDBusConnection::sessionBus();
    if (!bus.isConnected()) return;

    bus.registerObject(
        QStringLiteral("/StatusNotifierWatcher"),
        this,
        QDBusConnection::ExportAdaptors
    );
    m_watcherActive = bus.registerService(QStringLiteral("org.kde.StatusNotifierWatcher"));
    emit watcherActiveChanged();

    auto *watcher = new QDBusServiceWatcher(this);
    watcher->setConnection(bus);
    watcher->setWatchMode(QDBusServiceWatcher::WatchForUnregistration);
    connect(watcher, &QDBusServiceWatcher::serviceOwnerChanged,
            this, &TrayService::handleServiceOwnerChanged);
}

void TrayService::registerItem(const QString &serviceOrPath, const QString &sender)
{
    QString busName;
    QString objectPath;

    if (serviceOrPath.startsWith(QLatin1Char('/'))) {
        busName = sender;
        objectPath = serviceOrPath;
    } else {
        busName = serviceOrPath;
        objectPath = QStringLiteral("/StatusNotifierItem");
    }

    if (busName.isEmpty()) {
        return;
    }

    const QString id = busName + objectPath;
    if (m_registeredIds.contains(id)) {
        refreshItem(id);
        return;
    }

    m_registeredIds.append(id);
    m_items.append(fetchItemMetadata(id, busName, objectPath));
    emit itemsChanged();

    if (m_adaptor) {
        emit m_adaptor->StatusNotifierItemRegistered(id);
    }
}

void TrayService::handleServiceOwnerChanged(const QString &name, const QString &oldOwner, const QString &newOwner)
{
    Q_UNUSED(oldOwner)
    if (!newOwner.isEmpty()) return;

    bool changed = false;
    for (int i = m_items.size() - 1; i >= 0; --i) {
        const QVariantMap item = m_items.at(i).toMap();
        if (item.value(QStringLiteral("busName")).toString() == name) {
            const QString id = item.value(QStringLiteral("id")).toString();
            m_registeredIds.removeAll(id);
            m_items.removeAt(i);
            changed = true;
            if (m_adaptor) {
                emit m_adaptor->StatusNotifierItemUnregistered(id);
            }
        }
    }
    if (changed) {
        emit itemsChanged();
    }
}

QVariantMap TrayService::fetchItemMetadata(const QString &id, const QString &busName, const QString &objectPath) const
{
    QDBusInterface iface(
        busName,
        objectPath,
        QStringLiteral("org.kde.StatusNotifierItem"),
        QDBusConnection::sessionBus()
    );

    QString title = iface.property("Title").toString();
    QString iconName = iface.property("IconName").toString();
    QString status = iface.property("Status").toString();

    if (title.isEmpty()) title = busName.section(QLatin1Char('.'), -1);
    if (iconName.isEmpty()) iconName = QStringLiteral("application-x-executable");
    if (status.isEmpty()) status = QStringLiteral("Active");

    return QVariantMap{
        {QStringLiteral("id"), id},
        {QStringLiteral("busName"), busName},
        {QStringLiteral("objectPath"), objectPath},
        {QStringLiteral("title"), title},
        {QStringLiteral("iconName"), iconName},
        {QStringLiteral("status"), status},
    };
}

void TrayService::refreshItem(const QString &id)
{
    for (int i = 0; i < m_items.size(); ++i) {
        const QVariantMap existing = m_items.at(i).toMap();
        if (existing.value(QStringLiteral("id")).toString() == id) {
            m_items[i] = fetchItemMetadata(
                id,
                existing.value(QStringLiteral("busName")).toString(),
                existing.value(QStringLiteral("objectPath")).toString()
            );
            emit itemsChanged();
            return;
        }
    }
}

void TrayService::activateItem(const QString &service, int x, int y)
{
    for (const QVariant &v : m_items) {
        const QVariantMap item = v.toMap();
        if (item.value(QStringLiteral("id")).toString() == service ||
            item.value(QStringLiteral("busName")).toString() == service) {
            QDBusInterface iface(
                item.value(QStringLiteral("busName")).toString(),
                item.value(QStringLiteral("objectPath")).toString(),
                QStringLiteral("org.kde.StatusNotifierItem"),
                QDBusConnection::sessionBus()
            );
            iface.asyncCall(QStringLiteral("Activate"), x, y);
            return;
        }
    }
}

void TrayService::contextMenuItem(const QString &service, int x, int y)
{
    for (const QVariant &v : m_items) {
        const QVariantMap item = v.toMap();
        if (item.value(QStringLiteral("id")).toString() == service ||
            item.value(QStringLiteral("busName")).toString() == service) {
            QDBusInterface iface(
                item.value(QStringLiteral("busName")).toString(),
                item.value(QStringLiteral("objectPath")).toString(),
                QStringLiteral("org.kde.StatusNotifierItem"),
                QDBusConnection::sessionBus()
            );
            iface.asyncCall(QStringLiteral("ContextMenu"), x, y);
            return;
        }
    }
}

void TrayService::secondaryActivateItem(const QString &service, int x, int y)
{
    for (const QVariant &v : m_items) {
        const QVariantMap item = v.toMap();
        if (item.value(QStringLiteral("id")).toString() == service ||
            item.value(QStringLiteral("busName")).toString() == service) {
            QDBusInterface iface(
                item.value(QStringLiteral("busName")).toString(),
                item.value(QStringLiteral("objectPath")).toString(),
                QStringLiteral("org.kde.StatusNotifierItem"),
                QDBusConnection::sessionBus()
            );
            iface.asyncCall(QStringLiteral("SecondaryActivate"), x, y);
            return;
        }
    }
}

} // namespace krane
