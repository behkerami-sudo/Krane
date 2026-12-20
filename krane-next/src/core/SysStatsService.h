#pragma once

#include <QObject>
#include <QString>
#include <QTimer>

namespace krane {

class SysStatsService : public QObject {
    Q_OBJECT

    Q_PROPERTY(bool active READ active WRITE setActive NOTIFY activeChanged)
    Q_PROPERTY(double cpuUsage READ cpuUsage NOTIFY statsChanged)
    Q_PROPERTY(double memoryUsage READ memoryUsage NOTIFY statsChanged)
    Q_PROPERTY(double memoryUsedGiB READ memoryUsedGiB NOTIFY statsChanged)
    Q_PROPERTY(double memoryTotalGiB READ memoryTotalGiB NOTIFY statsChanged)
    Q_PROPERTY(double temperatureC READ temperatureC NOTIFY statsChanged)
    Q_PROPERTY(QString uptimeText READ uptimeText NOTIFY statsChanged)
    Q_PROPERTY(double rssMemoryMb READ rssMemoryMb NOTIFY statsChanged)
    Q_PROPERTY(QString renderLoopName READ renderLoopName CONSTANT)

public:
    explicit SysStatsService(QObject *parent = nullptr);

    bool active() const { return m_active; }
    void setActive(bool active);

    double cpuUsage() const { return m_cpuUsage; }
    double memoryUsage() const { return m_memoryUsage; }
    double memoryUsedGiB() const { return m_memoryUsedGiB; }
    double memoryTotalGiB() const { return m_memoryTotalGiB; }
    double temperatureC() const { return m_temperatureC; }
    QString uptimeText() const { return m_uptimeText; }
    double rssMemoryMb() const { return m_rssMemoryMb; }
    QString renderLoopName() const { return m_renderLoopName; }

    Q_INVOKABLE void sample();

signals:
    void activeChanged();
    void statsChanged();

private:
    void readCpu();
    void readMemory();
    void readTemperature();
    void readUptime();
    void readSelfRss();
    void discoverThermalPath();

    QTimer m_timer;
    bool m_active = true;
    qulonglong m_prevTotal = 0;
    qulonglong m_prevIdle = 0;
    QString m_cpuThermalPath;
    QString m_renderLoopName;

    double m_cpuUsage = 0.0;
    double m_memoryUsage = 0.0;
    double m_memoryUsedGiB = 0.0;
    double m_memoryTotalGiB = 0.0;
    double m_temperatureC = -1.0;
    double m_rssMemoryMb = 0.0;
    QString m_uptimeText;
};

} // namespace krane
