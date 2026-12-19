#pragma once

#include <QObject>
#include <QString>
#include <QStringList>
#include <QTimer>
#include <QVariantList>

namespace krane {

class NetworkService : public QObject {
    Q_OBJECT

    Q_PROPERTY(bool available READ available NOTIFY stateChanged)
    Q_PROPERTY(bool wifiEnabled READ wifiEnabled WRITE setWifiEnabled NOTIFY stateChanged)
    Q_PROPERTY(bool connected READ connected NOTIFY stateChanged)
    Q_PROPERTY(bool connecting READ connecting NOTIFY stateChanged)
    Q_PROPERTY(QString activeName READ activeName NOTIFY stateChanged)
    Q_PROPERTY(QString connectionType READ connectionType NOTIFY stateChanged)
    Q_PROPERTY(int signalStrength READ signalStrength NOTIFY stateChanged)
    Q_PROPERTY(QString statusIcon READ statusIcon NOTIFY stateChanged)
    Q_PROPERTY(QVariantList wifiNetworks READ wifiNetworks NOTIFY wifiNetworksChanged)
    Q_PROPERTY(bool scanning READ scanning NOTIFY scanningChanged)
    Q_PROPERTY(QString lastError READ lastError NOTIFY errorChanged)

public:
    explicit NetworkService(QObject *parent = nullptr);

    bool available() const { return m_available; }
    bool wifiEnabled() const { return m_wifiEnabled; }
    bool connected() const { return m_connected; }
    bool connecting() const { return m_connecting; }
    QString activeName() const { return m_activeName; }
    QString connectionType() const { return m_connectionType; }
    int signalStrength() const { return m_signalStrength; }
    QString statusIcon() const;
    QVariantList wifiNetworks() const { return m_wifiNetworks; }
    bool scanning() const { return m_scanning; }
    QString lastError() const { return m_lastError; }

    Q_INVOKABLE void refresh();
    Q_INVOKABLE void setWifiEnabled(bool enabled);
    Q_INVOKABLE void toggleWifi();
    Q_INVOKABLE void scanWifi();
    Q_INVOKABLE void connectWifi(const QString &ssid, const QString &password = QString());
    Q_INVOKABLE void disconnectWifi();
    Q_INVOKABLE void clearError();

signals:
    void stateChanged();
    void wifiNetworksChanged();
    void scanningChanged();
    void errorChanged();

private slots:
    void onNmPropertiesChanged(const QString &interface, const QVariantMap &changed, const QStringList &invalidated);
    void onNmStateChanged(uint state);
    void scheduleRefresh();

private:
    void subscribeSignals();
    void refreshWifiList();
    QString findSavedConnectionPath(const QString &ssid) const;
    QString findAccessPointPath(const QString &ssid) const;
    void setError(const QString &msg);

    bool m_available = false;
    bool m_signalsConnected = false;
    bool m_wifiEnabled = false;
    bool m_connected = false;
    bool m_connecting = false;
    QString m_activeName;
    QString m_activeApPath;
    QString m_connectionType = QStringLiteral("offline");
    int m_signalStrength = 0;
    QString m_wifiDevicePath;
    QVariantList m_wifiNetworks;
    bool m_scanning = false;
    QString m_lastError;
    QTimer m_refreshTimer;
    QTimer m_pollTimer;
};

} // namespace krane
