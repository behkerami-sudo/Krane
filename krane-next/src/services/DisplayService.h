#pragma once

#include <QObject>
#include <QString>
#include <QStringList>

namespace krane {

// Manages X11 screen orientation via xrandr, keeps touchscreen coordinate matrix
// aligned via xinput (essential for Lenovo Chromebook Duet 1200x1920 panel), and
// optionally tracks net.hadess.SensorProxy for tablet auto-rotation.
class DisplayService : public QObject {
    Q_OBJECT

    Q_PROPERTY(bool available READ available NOTIFY stateChanged)
    Q_PROPERTY(bool sensorAvailable READ sensorAvailable NOTIFY stateChanged)
    Q_PROPERTY(bool autoRotate READ autoRotate WRITE setAutoRotate NOTIFY stateChanged)
    Q_PROPERTY(QString rotation READ rotation NOTIFY stateChanged)
    Q_PROPERTY(QString outputName READ outputName NOTIFY stateChanged)
    Q_PROPERTY(QString lastError READ lastError NOTIFY errorChanged)

public:
    explicit DisplayService(QObject *parent = nullptr);
    ~DisplayService() override;

    bool available() const { return m_available; }
    bool sensorAvailable() const { return m_sensorAvailable; }
    bool autoRotate() const { return m_autoRotate; }
    QString rotation() const { return m_rotation; }
    QString outputName() const { return m_outputName; }
    QString lastError() const { return m_lastError; }

    Q_INVOKABLE void refresh();
    Q_INVOKABLE void setRotation(const QString &rotation);
    Q_INVOKABLE void rotateNext();
    Q_INVOKABLE void setAutoRotate(bool enabled);
    Q_INVOKABLE void toggleAutoRotate();

signals:
    void stateChanged();
    void errorChanged();
    void rotationChanged(const QString &rotation);
    void osdRequested(const QString &icon, const QString &label, double normalized);

private slots:
    void onSensorPropertiesChanged(const QString &interface, const QVariantMap &changed, const QStringList &invalidated);

private:
    void discoverOutput();
    void discoverTouchDevices();
    void applyTouchMatrix(const QString &rotation);
    void checkSensorProxy();
    void setSensorClaimed(bool claim);
    void setError(const QString &msg);
    static QString mapSensorOrientation(const QString &orientation);

    bool m_available = false;
    bool m_sensorAvailable = false;
    bool m_sensorClaimed = false;
    bool m_autoRotate = false;
    QString m_rotation = QStringLiteral("normal");
    QString m_outputName;
    QStringList m_touchDeviceIds;
    QString m_xrandrBin;
    QString m_xinputBin;
    QString m_lastError;
};

} // namespace krane
