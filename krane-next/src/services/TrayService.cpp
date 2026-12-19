#include "TrayService.h"
#include "core/IconProvider.h"

#include <QDBusArgument>
#include <QDBusConnection>
#include <QDBusInterface>
#include <QDBusMessage>
#include <QDBusObjectPath>
#include <QDBusPendingCallWatcher>
#include <QDBusVariant>
#include <QDateTime>
#include <QImage>
#include <QPixmap>
#include <QVariantMap>
#include <utility>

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

void TrayService::setError(const QString &msg)
{
    if (m_lastError == msg) return;
    m_lastError = msg;
    emit errorChanged();
}

void TrayService::setupWatcher()
{
    QDBusConnection bus = QDBusConnection::sessionBus();
    if (!bus.isConnected()) {
        setError(QStringLiteral("Session D-Bus unavailable; system tray disabled"));
        return;
    }

    bus.registerObject(
        QStringLiteral("/StatusNotifierWatcher"),
        this,
        QDBusConnection::ExportAdaptors
    );
    m_watcherActive = bus.registerService(QStringLiteral("org.kde.StatusNotifierWatcher"));
    if (!m_watcherActive) {
        setError(QStringLiteral("Another system tray watcher already owns org.kde.StatusNotifierWatcher"));
    } else {
        setError(QString());
    }
    emit watcherActiveChanged();

    m_serviceWatcher = new QDBusServiceWatcher(this);
    m_serviceWatcher->setConnection(bus);
    m_serviceWatcher->setWatchMode(QDBusServiceWatcher::WatchForUnregistration);
    connect(m_serviceWatcher, &QDBusServiceWatcher::serviceOwnerChanged,
            this, &TrayService::handleServiceOwnerChanged);
}

void TrayService::subscribeItemSignals(const QString &busName, const QString &objectPath)
{
    QDBusConnection bus = QDBusConnection::sessionBus();
    static const QStringList sigs = {
        QStringLiteral("NewIcon"),
        QStringLiteral("NewTitle"),
        QStringLiteral("NewStatus"),
        QStringLiteral("NewAttentionIcon"),
        QStringLiteral("NewToolTip"),
    };
    for (const QString &sig : sigs) {
        bus.connect(
            busName,
            objectPath,
            QStringLiteral("org.kde.StatusNotifierItem"),
            sig,
            this,
            SLOT(onSniUpdated())
        );
    }
}

void TrayService::onSniUpdated()
{
    for (const QString &id : std::as_const(m_registeredIds)) {
        refreshItem(id);
    }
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

    if (m_serviceWatcher) {
        m_serviceWatcher->addWatchedService(busName);
    }
    subscribeItemSignals(busName, objectPath);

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

    if (m_serviceWatcher) {
        m_serviceWatcher->removeWatchedService(name);
    }

    bool changed = false;
    for (int i = m_items.size() - 1; i >= 0; --i) {
        const QVariantMap item = m_items.at(i).toMap();
        if (item.value(QStringLiteral("busName")).toString() == name) {
            const QString id = item.value(QStringLiteral("id")).toString();
            IconProvider::removePixmap(QStringLiteral("sni:") + id);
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

QString TrayService::extractIconPixmap(const QString &id, const QVariant &pixmapProp) const
{
    if (!pixmapProp.canConvert<QDBusArgument>()) {
        return {};
    }
    const QDBusArgument arg = pixmapProp.value<QDBusArgument>();
    int bestWidth = 0;
    QImage bestImg;

    arg.beginArray();
    while (!arg.atEnd()) {
        int w = 0;
        int h = 0;
        QByteArray bytes;
        arg.beginStructure();
        arg >> w >> h >> bytes;
        arg.endStructure();

        if (w > 0 && h > 0 && bytes.size() == w * h * 4 && w >= bestWidth) {
            // SNI IconPixmap is network byte order ARGB32; convert safely to host QImage::Format_ARGB32
            QImage img(w, h, QImage::Format_ARGB32);
            const auto *src = reinterpret_cast<const uchar *>(bytes.constData());
            for (int y = 0; y < h; ++y) {
                auto *dst = reinterpret_cast<QRgb *>(img.scanLine(y));
                for (int x = 0; x < w; ++x) {
                    const int idx = (y * w + x) * 4;
                    dst[x] = qRgba(src[idx + 1], src[idx + 2], src[idx + 3], src[idx]);
                }
            }
            bestWidth = w;
            bestImg = img;
        }
    }
    arg.endArray();

    if (bestImg.isNull()) return {};
    const QString key = QStringLiteral("sni:") + id;
    IconProvider::registerPixmap(key, QPixmap::fromImage(bestImg));
    return key;
}

QVariantMap TrayService::fetchItemMetadata(const QString &id, const QString &busName, const QString &objectPath) const
{
    QDBusInterface iface(
        busName,
        objectPath,
        QStringLiteral("org.kde.StatusNotifierItem"),
        QDBusConnection::sessionBus()
    );

    QString title;
    QString iconName;
    QString status = QStringLiteral("Active");
    QString menuPath;

    if (iface.isValid()) {
        iface.setTimeout(350);
        title = iface.property("Title").toString();
        iconName = iface.property("IconName").toString();
        const QString s = iface.property("Status").toString();
        if (!s.isEmpty()) status = s;
        menuPath = iface.property("Menu").value<QDBusObjectPath>().path();

        if (iconName.isEmpty()) {
            const QString pixKey = extractIconPixmap(id, iface.property("IconPixmap"));
            if (!pixKey.isEmpty()) {
                iconName = pixKey;
            }
        }
    }

    if (title.isEmpty()) title = busName.section(QLatin1Char('.'), -1);
    if (iconName.isEmpty()) iconName = QStringLiteral("application-x-executable");

    return QVariantMap{
        {QStringLiteral("id"), id},
        {QStringLiteral("busName"), busName},
        {QStringLiteral("objectPath"), objectPath},
        {QStringLiteral("menuPath"), menuPath},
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
            const QVariantMap updated = fetchItemMetadata(
                id,
                existing.value(QStringLiteral("busName")).toString(),
                existing.value(QStringLiteral("objectPath")).toString()
            );
            if (updated != existing) {
                m_items[i] = updated;
                emit itemsChanged();
            }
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
            auto *w = new QDBusPendingCallWatcher(iface.asyncCall(QStringLiteral("Activate"), x, y), this);
            connect(w, &QDBusPendingCallWatcher::finished, this, [this, w]() {
                if (w->isError()) setError(w->error().message());
                w->deleteLater();
            });
            return;
        }
    }
}

void TrayService::fetchDbusMenu(const QVariantMap &item, int x, int y)
{
    const QString busName = item.value(QStringLiteral("busName")).toString();
    const QString menuPath = item.value(QStringLiteral("menuPath")).toString();
    const QString serviceId = item.value(QStringLiteral("id")).toString();
    if (menuPath.isEmpty() || menuPath == QStringLiteral("/")) return;

    QDBusMessage msg = QDBusMessage::createMethodCall(
        busName,
        menuPath,
        QStringLiteral("com.canonical.dbusmenu"),
        QStringLiteral("GetLayout")
    );
    msg << 0 << 1 << QStringList{QStringLiteral("label"), QStringLiteral("icon-name"), QStringLiteral("type"), QStringLiteral("enabled")};

    auto *w = new QDBusPendingCallWatcher(QDBusConnection::sessionBus().asyncCall(msg), this);
    connect(w, &QDBusPendingCallWatcher::finished, this, [this, w, serviceId, x, y]() {
        const QDBusMessage reply = w->reply();
        w->deleteLater();
        if (reply.type() != QDBusMessage::ReplyMessage || reply.arguments().size() < 2) {
            return;
        }
        const QDBusArgument rootStruct = reply.arguments().at(1).value<QDBusArgument>();
        int rootId = 0;
        QVariantMap rootProps;
        QVariantList menuItems;

        rootStruct.beginStructure();
        rootStruct >> rootId;
        rootProps = qdbus_cast<QVariantMap>(rootStruct);
        rootStruct.beginArray();
        while (!rootStruct.atEnd()) {
            QDBusVariant childVar;
            rootStruct >> childVar;
            if (!childVar.variant().canConvert<QDBusArgument>()) continue;
            const QDBusArgument childArg = childVar.variant().value<QDBusArgument>();
            int cid = 0;
            QVariantMap cprops;
            childArg.beginStructure();
            childArg >> cid;
            cprops = qdbus_cast<QVariantMap>(childArg);
            childArg.beginArray();
            childArg.endArray();
            childArg.endStructure();

            if (cprops.value(QStringLiteral("type")).toString() == QStringLiteral("separator")) {
                menuItems.append(QVariantMap{{QStringLiteral("separator"), true}});
                continue;
            }
            QString label = cprops.value(QStringLiteral("label")).toString();
            label.remove(QLatin1Char('_')); // strip mnemonic underscores
            if (label.isEmpty()) continue;
            menuItems.append(QVariantMap{
                {QStringLiteral("id"), QString::number(cid)},
                {QStringLiteral("label"), label},
                {QStringLiteral("icon"), cprops.value(QStringLiteral("icon-name")).toString()},
                {QStringLiteral("enabled"), cprops.value(QStringLiteral("enabled"), true).toBool()},
            });
        }
        rootStruct.endArray();
        rootStruct.endStructure();

        if (!menuItems.isEmpty()) {
            emit menuReady(serviceId, menuItems, x, y);
        }
    });
}

void TrayService::contextMenuItem(const QString &service, int x, int y)
{
    for (const QVariant &v : m_items) {
        const QVariantMap item = v.toMap();
        if (item.value(QStringLiteral("id")).toString() == service ||
            item.value(QStringLiteral("busName")).toString() == service) {
            const QString menuPath = item.value(QStringLiteral("menuPath")).toString();
            if (!menuPath.isEmpty() && menuPath != QStringLiteral("/")) {
                fetchDbusMenu(item, x, y);
                return;
            }
            QDBusInterface iface(
                item.value(QStringLiteral("busName")).toString(),
                item.value(QStringLiteral("objectPath")).toString(),
                QStringLiteral("org.kde.StatusNotifierItem"),
                QDBusConnection::sessionBus()
            );
            auto *w = new QDBusPendingCallWatcher(iface.asyncCall(QStringLiteral("ContextMenu"), x, y), this);
            connect(w, &QDBusPendingCallWatcher::finished, this, [this, w]() {
                if (w->isError()) setError(w->error().message());
                w->deleteLater();
            });
            return;
        }
    }
}

void TrayService::triggerMenuItem(const QString &service, int menuItemId)
{
    for (const QVariant &v : m_items) {
        const QVariantMap item = v.toMap();
        if (item.value(QStringLiteral("id")).toString() == service) {
            const QString menuPath = item.value(QStringLiteral("menuPath")).toString();
            if (menuPath.isEmpty()) return;
            QDBusMessage msg = QDBusMessage::createMethodCall(
                item.value(QStringLiteral("busName")).toString(),
                menuPath,
                QStringLiteral("com.canonical.dbusmenu"),
                QStringLiteral("Event")
            );
            msg << menuItemId
                << QStringLiteral("clicked")
                << QVariant::fromValue(QDBusVariant(0))
                << static_cast<uint>(QDateTime::currentSecsSinceEpoch());
            QDBusConnection::sessionBus().asyncCall(msg);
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
