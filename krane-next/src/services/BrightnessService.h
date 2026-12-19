#pragma once

#include <QObject>
#include <QString>
#include <QTimer>

namespace krane {

class BrightnessService : public QObject {
    Q_OBJECT

    Q_PROPERTY(bool available READ available NOTIFY stateChanged)
    Q_PROPERTY(int brightness READ brightness WRITE setBrightness NOTIFY stateChanged)
    Q_PROPERTY(QString deviceName READ deviceName NOTIFY stateChanged)
    Q_PROPERTY(QString lastError READ lastError NOTIFY errorChanged)

public:
    explicit BrightnessService(QObject *parent = nullptr);

    bool available() const { return m_available; }
    int brightness() const { return m_brightness; }
    QString deviceName() const { return m_deviceName; }
    QString lastError() const { return m_lastError; }

    Q_INVOKABLE void refresh();
    Q_INVOKABLE void setBrightness(int percent);
    Q_INVOKABLE void changeBrightness(int delta);

signals:
    void stateChanged();
    void errorChanged();
    void osdRequested(const QString &icon, const QString &label, double normalized);

private:
    bool discoverBacklight();
    bool writeBacklight(int percent);
    void setError(const QString &msg);

    bool m_available = false;
    QString m_deviceName;
    QString m_devicePath;
    QString m_lastError;
    int m_maxBrightness = 100;
    int m_brightness = 100;
    QTimer m_debounceTimer;
    int m_pendingPercent = -1;
};

} // namespace krane
