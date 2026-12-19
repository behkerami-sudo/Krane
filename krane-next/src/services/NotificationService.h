#pragma once

#include <QDBusAbstractAdaptor>
#include <QHash>
#include <QObject>
#include <QString>
#include <QStringList>
#include <QTimer>
#include <QVariantList>
#include <QVariantMap>

namespace krane {

class NotificationService;

class NotificationsAdaptor : public QDBusAbstractAdaptor {
    Q_OBJECT
    Q_CLASSINFO("D-Bus Interface", "org.freedesktop.Notifications")

public:
    explicit NotificationsAdaptor(NotificationService *service);

public slots:
    QStringList GetCapabilities() const;
    uint Notify(
        const QString &appName,
        uint replacesId,
        const QString &appIcon,
        const QString &summary,
        const QString &body,
        const QStringList &actions,
        const QVariantMap &hints,
        int expireTimeout
    );
    void CloseNotification(uint id);
    QString GetServerInformation(QString &vendor, QString &version, QString &specVersion) const;

signals:
    void NotificationClosed(uint id, uint reason);
    void ActionInvoked(uint id, const QString &actionKey);

private:
    NotificationService *m_service;
};

class NotificationService : public QObject {
    Q_OBJECT

    Q_PROPERTY(QVariantList history READ history NOTIFY historyChanged)
    Q_PROPERTY(QVariantList activeToasts READ activeToasts NOTIFY activeToastsChanged)
    Q_PROPERTY(int unreadCount READ unreadCount NOTIFY historyChanged)
    Q_PROPERTY(bool doNotDisturb READ doNotDisturb WRITE setDoNotDisturb NOTIFY doNotDisturbChanged)
    Q_PROPERTY(bool serverActive READ serverActive NOTIFY serverActiveChanged)
    Q_PROPERTY(QString lastError READ lastError NOTIFY errorChanged)

public:
    explicit NotificationService(QObject *parent = nullptr);

    QVariantList history() const { return m_history; }
    QVariantList activeToasts() const { return m_activeToasts; }
    int unreadCount() const { return m_history.size(); }

    bool doNotDisturb() const { return m_doNotDisturb; }
    void setDoNotDisturb(bool dnd);

    bool serverActive() const { return m_serverActive; }
    QString lastError() const { return m_lastError; }

    Q_INVOKABLE void registerDbusService();
    Q_INVOKABLE void dismissToast(uint id);
    Q_INVOKABLE void removeNotification(uint id);
    Q_INVOKABLE void clearAll();
    Q_INVOKABLE void invokeAction(uint id, const QString &actionKey);
    Q_INVOKABLE void pushInternalNotification(const QString &appName, const QString &summary, const QString &body, const QString &icon = QString());

    uint handleNotify(
        const QString &appName,
        uint replacesId,
        const QString &appIcon,
        const QString &summary,
        const QString &body,
        const QStringList &actions,
        const QVariantMap &hints,
        int expireTimeout
    );
    void handleCloseNotification(uint id, uint reason = 3);

signals:
    void historyChanged();
    void activeToastsChanged();
    void doNotDisturbChanged();
    void serverActiveChanged();
    void errorChanged();

private:
    void removeFromToasts(uint id);
    static QVariantList parseActions(const QStringList &rawActions);
    void setError(const QString &msg);

    NotificationsAdaptor *m_adaptor = nullptr;
    bool m_serverActive = false;
    bool m_doNotDisturb = false;
    uint m_nextId = 1;
    QString m_lastError;

    QVariantList m_history;
    QVariantList m_activeToasts;
    QHash<uint, QTimer *> m_toastTimers;
};

} // namespace krane
