#include "SysStatsService.h"

#include <QDir>
#include <QFile>
#include <QRegularExpression>
#include <QTextStream>

namespace krane {

SysStatsService::SysStatsService(QObject *parent)
    : QObject(parent)
{
    m_timer.setInterval(2000);
    connect(&m_timer, &QTimer::timeout, this, &SysStatsService::sample);
    sample();
    m_timer.start();
}

void SysStatsService::sample()
{
    readCpu();
    readMemory();
    readTemperature();
    readUptime();
    emit statsChanged();
}

void SysStatsService::readCpu()
{
    QFile file(QStringLiteral("/proc/stat"));
    if (!file.open(QIODevice::ReadOnly | QIODevice::Text)) return;

    const QString line = QString::fromLatin1(file.readLine());
    const QStringList parts = line.split(QRegularExpression(QStringLiteral(R"(\s+)")), Qt::SkipEmptyParts);
    if (parts.size() < 5 || parts.first() != QStringLiteral("cpu")) return;

    qulonglong total = 0;
    for (int i = 1; i < parts.size(); ++i) {
        total += parts.at(i).toULongLong();
    }
    const qulonglong idle = parts.at(4).toULongLong()
        + (parts.size() > 5 ? parts.at(5).toULongLong() : 0);

    if (m_prevTotal > 0 && total > m_prevTotal) {
        const qulonglong diffTotal = total - m_prevTotal;
        const qulonglong diffIdle = idle - m_prevIdle;
        m_cpuUsage = qBound(0.0, static_cast<double>(diffTotal - diffIdle) / static_cast<double>(diffTotal), 1.0);
    }

    m_prevTotal = total;
    m_prevIdle = idle;
}

void SysStatsService::readMemory()
{
    QFile file(QStringLiteral("/proc/meminfo"));
    if (!file.open(QIODevice::ReadOnly | QIODevice::Text)) return;

    qulonglong totalKb = 0;
    qulonglong availKb = 0;

    QTextStream in(&file);
    while (!in.atEnd()) {
        const QString line = in.readLine();
        if (line.startsWith(QStringLiteral("MemTotal:"))) {
            totalKb = line.section(QRegularExpression(QStringLiteral(R"(\s+)")), 1, 1).toULongLong();
        } else if (line.startsWith(QStringLiteral("MemAvailable:"))) {
            availKb = line.section(QRegularExpression(QStringLiteral(R"(\s+)")), 1, 1).toULongLong();
        }
        if (totalKb > 0 && availKb > 0) break;
    }

    if (totalKb > 0) {
        const qulonglong usedKb = (totalKb > availKb) ? (totalKb - availKb) : 0;
        m_memoryTotalGiB = static_cast<double>(totalKb) / (1024.0 * 1024.0);
        m_memoryUsedGiB = static_cast<double>(usedKb) / (1024.0 * 1024.0);
        m_memoryUsage = static_cast<double>(usedKb) / static_cast<double>(totalKb);
    }
}

void SysStatsService::readTemperature()
{
    // Prefer ARM SoC thermal zones under /sys/class/thermal/thermal_zone*
    QDir thermalDir(QStringLiteral("/sys/class/thermal"));
    if (!thermalDir.exists()) {
        m_temperatureC = -1.0;
        return;
    }

    double hottest = -1.0;
    const QStringList zones = thermalDir.entryList({QStringLiteral("thermal_zone*")}, QDir::Dirs);
    for (const QString &zone : zones) {
        QFile tempFile(thermalDir.filePath(zone + QStringLiteral("/temp")));
        if (!tempFile.open(QIODevice::ReadOnly | QIODevice::Text)) continue;
        bool ok = false;
        const double milliC = QString::fromLatin1(tempFile.readAll()).trimmed().toDouble(&ok);
        if (ok && milliC > 0.0 && milliC < 150000.0) {
            const double c = milliC / 1000.0;
            if (c > hottest) hottest = c;
        }
    }
    m_temperatureC = hottest;
}

void SysStatsService::readUptime()
{
    QFile file(QStringLiteral("/proc/uptime"));
    if (!file.open(QIODevice::ReadOnly | QIODevice::Text)) return;

    const double secs = QString::fromLatin1(file.readAll()).section(QLatin1Char(' '), 0, 0).toDouble();
    const qint64 totalMin = static_cast<qint64>(secs) / 60;
    const qint64 hours = totalMin / 60;
    const qint64 mins = totalMin % 60;
    if (hours >= 24) {
        m_uptimeText = QStringLiteral("%1d %2h").arg(hours / 24).arg(hours % 24);
    } else if (hours > 0) {
        m_uptimeText = QStringLiteral("%1h %2m").arg(hours).arg(mins);
    } else {
        m_uptimeText = QStringLiteral("%1m").arg(mins);
    }
}

} // namespace krane
