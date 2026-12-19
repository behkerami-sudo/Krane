#pragma once

#include <QObject>
#include <QString>
#include <QTimer>
#include <QVariantList>

namespace krane {

class BluetoothService : public QObject {
    Q_OBJECT

    Q_PROPERTY(bool available READ available NOTIFY stateChanged)
    Q_PROPERTY(bool powered READ powered WRITE setPowered NOTIFY stateChanged)
    Q_PROPERTY(bool discovering READ discovering NOTIFY stateChanged)
    Q_PROPERTY(QVariantList devices READ devices NOTIFY devicesChanged)
    Q_PROPERTY(QString connectedDeviceName READ connectedDeviceName NOTIFY stateChanged)

public:
    explicit BluetoothService(QObject *parent = nullptr);

    bool available() const { return m_available; }
    bool powered() const { return m_powered; }
    bool discovering() const { return m_discovering; }
    QVariantList devices() const { return m_devices; }
    QString connectedDeviceName() const { return m_connectedDeviceName; }

    Q_INVOKABLE void refresh();
    Q_INVOKABLE void setPowered(bool on);
    Q_INVOKABLE void togglePower();
    Q_INVOKABLE void setDiscovering(bool on);
    Q_INVOKABLE void toggleDeviceConnection(const QString &objectPath);

signals:
    void stateChanged();
    void devicesChanged();

private:
    bool m_available = false;
    bool m_powered = false;
    bool m_discovering = false;
    QString m_adapterPath;
    QString m_connectedDeviceName;
    QVariantList m_devices;
    QTimer m_pollTimer;
};

} // namespace krane
