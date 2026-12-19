#include "NotificationService.h"
#include "core/CoreUtils.h"

#include <QDBusConnection>
#include <QDateTime>

namespace krane {

NotificationsAdaptor::NotificationsAdaptor(NotificationService *service)
    : QDBusAbstractAdaptor(service)
    , m_service(service)
{
}

QStringList NotificationsAdaptor::GetCapabilities() const
{
    return {
        QStringLiteral("actions"),
        QStringLiteral("body"),
        QStringLiteral("body-markup"),
        QStringLiteral("icon-static"),
        QStringLiteral("persistence"),
    };
}

uint NotificationsAdaptor::Notify(
    const QString &appName,
    uint replacesId,
    const QString &appIcon,
    const QString &summary,
    const QString &body,
    const QStringList &actions,
    const QVariantMap &hints,
    int expireTimeout
)
{
    return m_service->handleNotify(appName, replacesId, appIcon, summary, body, actions, hints, expireTimeout);
}

void NotificationsAdaptor::CloseNotification(uint id)
{
    m_service->handleCloseNotification(id, 3);
}

QString NotificationsAdaptor::GetServerInformation(QString &vendor, QString &version, QString &specVersion) const
{
    vendor = QStringLiteral("Krane");
    version = QStringLiteral("0.2.0");
    specVersion = QStringLiteral("1.2");
    return QStringLiteral("Krane Next");
}

NotificationService::NotificationService(QObject *parent)
    : QObject(parent)
    , m_adaptor(new NotificationsAdaptor(this))
{
    registerDbusService();
}

void NotificationService::setError(const QString &msg)
{
    if (m_lastError == msg) return;
    m_lastError = msg;
    emit errorChanged();
}

void NotificationService::registerDbusService()
{
    QDBusConnection bus = QDBusConnection::sessionBus();
    if (!bus.isConnected()) {
        m_serverActive = false;
        setError(QStringLiteral("Session D-Bus unavailable; notifications are local only"));
        emit serverActiveChanged();
        return;
    }

    bus.registerObject(
        QStringLiteral("/org/freedesktop/Notifications"),
        this,
        QDBusConnection::ExportAdaptors
    );
    m_serverActive = bus.registerService(QStringLiteral("org.freedesktop.Notifications"));
    if (!m_serverActive) {
        setError(QStringLiteral("Another notification daemon already owns org.freedesktop.Notifications"));
    } else {
        setError(QString());
    }
    emit serverActiveChanged();
}

void NotificationService::setDoNotDisturb(bool dnd)
{
    if (m_doNotDisturb == dnd) return;
    m_doNotDisturb = dnd;
    if (dnd) {
        m_activeToasts.clear();
        for (QTimer *t : m_toastTimers) {
            t->stop();
            t->deleteLater();
        }
        m_toastTimers.clear();
        emit activeToastsChanged();
    }
    emit doNotDisturbChanged();
}

uint NotificationService::handleNotify(
    const QString &appName,
    uint replacesId,
    const QString &appIcon,
    const QString &summary,
    const QString &body,
    const QStringList &actions,
    const QVariantMap &hints,
    int expireTimeout
)
{
    if (m_nextId == 0) m_nextId = 1; // Spec forbids notification ID 0
    const uint id = (replacesId > 0) ? replacesId : m_nextId++;
    const int urgency = qBound(0, hints.value(QStringLiteral("urgency"), 1).toInt(), 2);
    const bool transient = hints.value(QStringLiteral("transient"), false).toBool();

    QString resolvedIcon = appIcon.trimmed();
    if (resolvedIcon.isEmpty()) {
        resolvedIcon = hints.value(QStringLiteral("image-path")).toString().trimmed();
    }
    if (resolvedIcon.isEmpty()) {
        resolvedIcon = QStringLiteral("preferences-desktop-notification-bell");
    }

    const QString cleanSummary = QString::fromStdString(utils::sanitizeNotificationMarkup(summary.toStdString()));
    const QString cleanBody = QString::fromStdString(utils::sanitizeNotificationMarkup(body.toStdString()));

    const QVariantMap entry{
        {QStringLiteral("id"), id},
        {QStringLiteral("appName"), appName.isEmpty() ? QStringLiteral("System") : appName},
        {QStringLiteral("appIcon"), resolvedIcon},
        {QStringLiteral("summary"), cleanSummary},
        {QStringLiteral("body"), cleanBody},
        {QStringLiteral("urgency"), urgency},
        {QStringLiteral("actions"), parseActions(actions)},
        {QStringLiteral("timestamp"), QDateTime::currentDateTime().toString(QStringLiteral("HH:mm"))},
    };

    if (!transient) {
        for (int i = 0; i < m_history.size(); ++i) {
            if (m_history.at(i).toMap().value(QStringLiteral("id")).toUInt() == id) {
                m_history.removeAt(i);
                break;
            }
        }
        m_history.prepend(entry);
        while (m_history.size() > 60) {
            m_history.removeLast();
        }
        emit historyChanged();
    }

    if (!m_doNotDisturb || urgency >= 2) {
        removeFromToasts(id);
        m_activeToasts.prepend(entry);
        while (m_activeToasts.size() > 4) {
            const uint droppedId = m_activeToasts.takeLast().toMap().value(QStringLiteral("id")).toUInt();
            if (QTimer *oldTimer = m_toastTimers.take(droppedId)) {
                oldTimer->stop();
                oldTimer->deleteLater();
            }
        }
        emit activeToastsChanged();

        // FreeDesktop Notifications Spec 1.2:
        //   expireTimeout == 0  -> never auto-expire (sticky until user dismisses)
        //   expireTimeout <  0  -> server default
        //   expireTimeout >  0  -> explicit duration in milliseconds
        int timeoutMs = 0;
        if (expireTimeout > 0) {
            timeoutMs = qBound(1000, expireTimeout, 60000);
        } else if (expireTimeout < 0) {
            timeoutMs = (urgency >= 2) ? 9000 : 5000;
        } else {
            // Sticky notification unless user explicitly dismisses it
            timeoutMs = 0;
        }

        if (timeoutMs > 0) {
            auto *timer = new QTimer(this);
            timer->setSingleShot(true);
            timer->setInterval(timeoutMs);
            connect(timer, &QTimer::timeout, this, [this, id]() {
                dismissToast(id);
            });
            m_toastTimers.insert(id, timer);
            timer->start();
        }
    }

    return id;
}

void NotificationService::handleCloseNotification(uint id, uint reason)
{
    removeFromToasts(id);
    bool removed = false;
    for (int i = 0; i < m_history.size(); ++i) {
        if (m_history.at(i).toMap().value(QStringLiteral("id")).toUInt() == id) {
            m_history.removeAt(i);
            removed = true;
            break;
        }
    }
    if (removed) {
        emit historyChanged();
    }
    if (m_adaptor) {
        emit m_adaptor->NotificationClosed(id, reason);
    }
}

void NotificationService::dismissToast(uint id)
{
    removeFromToasts(id);
}

void NotificationService::removeNotification(uint id)
{
    handleCloseNotification(id, 2);
}

void NotificationService::clearAll()
{
    const QVariantList old = m_history;
    m_history.clear();
    m_activeToasts.clear();
    for (QTimer *t : m_toastTimers) {
        t->stop();
        t->deleteLater();
    }
    m_toastTimers.clear();

    emit historyChanged();
    emit activeToastsChanged();

    if (m_adaptor) {
        for (const QVariant &v : old) {
            emit m_adaptor->NotificationClosed(v.toMap().value(QStringLiteral("id")).toUInt(), 2);
        }
    }
}

void NotificationService::invokeAction(uint id, const QString &actionKey)
{
    if (m_adaptor) {
        emit m_adaptor->ActionInvoked(id, actionKey);
    }
    dismissToast(id);
}

void NotificationService::pushInternalNotification(const QString &appName, const QString &summary, const QString &body, const QString &icon)
{
    handleNotify(appName, 0, icon, summary, body, {}, {}, -1);
}

void NotificationService::removeFromToasts(uint id)
{
    if (QTimer *timer = m_toastTimers.take(id)) {
        timer->stop();
        timer->deleteLater();
    }
    for (int i = 0; i < m_activeToasts.size(); ++i) {
        if (m_activeToasts.at(i).toMap().value(QStringLiteral("id")).toUInt() == id) {
            m_activeToasts.removeAt(i);
            emit activeToastsChanged();
            return;
        }
    }
}

QVariantList NotificationService::parseActions(const QStringList &rawActions)
{
    QVariantList out;
    for (int i = 0; i + 1 < rawActions.size(); i += 2) {
        const QString key = rawActions.at(i);
        const QString label = rawActions.at(i + 1);
        if (key == QStringLiteral("default") || label.isEmpty()) continue;
        out.append(QVariantMap{
            {QStringLiteral("key"), key},
            {QStringLiteral("label"), label},
        });
    }
    return out;
}

} // namespace krane
