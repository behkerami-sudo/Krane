#pragma once

#include <QDBusAbstractAdaptor>
#include <QDBusMessage>
#include <QDBusServiceWatcher>
#include <QObject>
#include <QString>
#include <QStringList>
#include <QVariantList>

namespace krane {

class TrayService;

class StatusNotifierWatcherAdaptor : public QDBusAbstractAdaptor {
    Q_OBJECT
    Q_CLASSINFO("D-Bus Interface", "org.kde.StatusNotifierWatcher")
    Q_PROPERTY(QStringList RegisteredStatusNotifierItems READ registeredItems)
    Q_PROPERTY(bool IsStatusNotifierHostRegistered READ isHostRegistered)
    Q_PROPERTY(int ProtocolVersion READ protocolVersion)

public:
    explicit StatusNotifierWatcherAdaptor(TrayService *service);

    QStringList registeredItems() const;
    bool isHostRegistered() const { return true; }
    int protocolVersion() const { return 0; }

public slots:
    void RegisterStatusNotifierItem(const QString &service, const QDBusMessage &message);
    void RegisterStatusNotifierHost(const QString &service);

signals:
    void StatusNotifierItemRegistered(const QString &service);
    void StatusNotifierItemUnregistered(const QString &service);
    void StatusNotifierHostRegistered();

private:
    TrayService *m_service;
};

class TrayService : public QObject {
    Q_OBJECT

    Q_PROPERTY(QVariantList items READ items NOTIFY itemsChanged)
    Q_PROPERTY(bool watcherActive READ watcherActive NOTIFY watcherActiveChanged)
    Q_PROPERTY(QString lastError READ lastError NOTIFY errorChanged)

public:
    explicit TrayService(QObject *parent = nullptr);

    QVariantList items() const { return m_items; }
    QStringList registeredItemIds() const { return m_registeredIds; }
    bool watcherActive() const { return m_watcherActive; }
    QString lastError() const { return m_lastError; }

    void registerItem(const QString &serviceOrPath, const QString &sender);

    Q_INVOKABLE void activateItem(const QString &service, int x, int y);
    Q_INVOKABLE void contextMenuItem(const QString &service, int x, int y);
    Q_INVOKABLE void triggerMenuItem(const QString &service, int menuItemId);
    Q_INVOKABLE void secondaryActivateItem(const QString &service, int x, int y);
    Q_INVOKABLE void refreshItem(const QString &id);

signals:
    void itemsChanged();
    void watcherActiveChanged();
    void errorChanged();
    void menuReady(const QString &serviceId, const QVariantList &menuItems, int x, int y);

private slots:
    void handleServiceOwnerChanged(const QString &name, const QString &oldOwner, const QString &newOwner);
    void onSniUpdated();

private:
    void setupWatcher();
    void subscribeItemSignals(const QString &busName, const QString &objectPath);
    QVariantMap fetchItemMetadata(const QString &id, const QString &busName, const QString &objectPath) const;
    QString extractIconPixmap(const QString &id, const QVariant &pixmapProp) const;
    void fetchDbusMenu(const QVariantMap &item, int x, int y);
    void setError(const QString &msg);

    StatusNotifierWatcherAdaptor *m_adaptor = nullptr;
    QDBusServiceWatcher *m_serviceWatcher = nullptr;
    bool m_watcherActive = false;
    QString m_lastError;
    QStringList m_registeredIds;
    QVariantList m_items;
};

} // namespace krane
