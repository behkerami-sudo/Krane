#pragma once

#include <QDBusAbstractAdaptor>
#include <QDBusMessage>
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

public:
    explicit TrayService(QObject *parent = nullptr);

    QVariantList items() const { return m_items; }
    QStringList registeredItemIds() const { return m_registeredIds; }
    bool watcherActive() const { return m_watcherActive; }

    void registerItem(const QString &serviceOrPath, const QString &sender);

    Q_INVOKABLE void activateItem(const QString &service, int x, int y);
    Q_INVOKABLE void contextMenuItem(const QString &service, int x, int y);
    Q_INVOKABLE void secondaryActivateItem(const QString &service, int x, int y);
    Q_INVOKABLE void refreshItem(const QString &id);

signals:
    void itemsChanged();
    void watcherActiveChanged();

private:
    void setupWatcher();
    void handleServiceOwnerChanged(const QString &name, const QString &oldOwner, const QString &newOwner);
    QVariantMap fetchItemMetadata(const QString &id, const QString &busName, const QString &objectPath) const;

    StatusNotifierWatcherAdaptor *m_adaptor = nullptr;
    bool m_watcherActive = false;
    QStringList m_registeredIds;
    QVariantList m_items;
};

} // namespace krane
