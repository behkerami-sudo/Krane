#include "SysStatsService.h"
#include "CoreUtils.h"

#include <QDir>
#include <QFile>
#include <QRegularExpression>
#include <QTextStream>
#include <cmath>
#include <unistd.h>

namespace krane {

SysStatsService::SysStatsService(QObject *parent)
    : QObject(parent)
{
    discoverThermalPath();
    const QString envLoop = qEnvironmentVariable("QSG_RENDER_LOOP");
    m_renderLoopName = envLoop.isEmpty() ? QStringLiteral("auto") : envLoop;
    m_timer.setInterval(3000);
    connect(&m_timer, &QTimer::timeout, this, &SysStatsService::sample);
    sample();
    if (m_active) {
        m_timer.start();
    }
}

void SysStatsService::setActive(bool active)
{
    if (m_active == active) return;
    m_active = active;
    if (m_active) {
        sample();
        m_timer.start();
    } else {
        m_timer.stop();
    }
    emit activeChanged();
}

void SysStatsService::discoverThermalPath()
{
    // Prefer MediaTek MT8183 SoC/CPU thermal zones over battery/charger zones
    QDir thermalDir(QStringLiteral("/sys/class/thermal"));
    if (!thermalDir.exists()) return;

    QString fallback;
    const QStringList zones = thermalDir.entryList({QStringLiteral("thermal_zone*")}, QDir::Dirs, QDir::Name);
    for (const QString &zone : zones) {
        const QString tempPath = thermalDir.filePath(zone + QStringLiteral("/temp"));
        if (!QFile::exists(tempPath)) continue;

        QFile typeFile(thermalDir.filePath(zone + QStringLiteral("/type")));
        QString typeName;
        if (typeFile.open(QIODevice::ReadOnly | QIODevice::Text)) {
            typeName = QString::fromLatin1(typeFile.readAll()).trimmed().toLower();
        }

        if (typeName.contains(QStringLiteral("cpu")) ||
            typeName.contains(QStringLiteral("soc")) ||
            typeName.contains(QStringLiteral("mtktscpu")) ||
            typeName.contains(QStringLiteral("package")) ||
            typeName.contains(QStringLiteral("big"))) {
            m_cpuThermalPath = tempPath;
            return;
        }
        if (fallback.isEmpty() && !typeName.contains(QStringLiteral("battery")) &&
            !typeName.contains(QStringLiteral("chg"))) {
            fallback = tempPath;
        }
    }
    m_cpuThermalPath = fallback;
}

void SysStatsService::sample()
{
    const double oldCpu = m_cpuUsage;
    const double oldMem = m_memoryUsage;
    const double oldTemp = m_temperatureC;
    const double oldRss = m_rssMemoryMb;
    const QString oldUp = m_uptimeText;

    readCpu();
    readMemory();
    readTemperature();
    readUptime();
    readSelfRss();

    if (std::abs(m_cpuUsage - oldCpu) >= 0.005 ||
        std::abs(m_memoryUsage - oldMem) >= 0.005 ||
        std::abs(m_temperatureC - oldTemp) >= 0.5 ||
        std::abs(m_rssMemoryMb - oldRss) >= 0.5 ||
        m_uptimeText != oldUp) {
        emit statsChanged();
    }
}

void SysStatsService::readCpu()
{
    static const QRegularExpression wsRx(QStringLiteral(R"(\s+)"));
    QFile file(QStringLiteral("/proc/stat"));
    if (!file.open(QIODevice::ReadOnly | QIODevice::Text)) return;

    const QString line = QString::fromLatin1(file.readLine());
    const QStringList parts = line.split(wsRx, Qt::SkipEmptyParts);
    if (parts.size() < 5 || parts.first() != QStringLiteral("cpu")) return;

    qulonglong total = 0;
    for (int i = 1; i < parts.size(); ++i) {
        total += parts.at(i).toULongLong();
    }
    const qulonglong idle = parts.at(4).toULongLong()
        + (parts.size() > 5 ? parts.at(5).toULongLong() : 0);

    if (m_prevTotal > 0) {
        m_cpuUsage = utils::computeCpuUsage(m_prevTotal, m_prevIdle, total, idle);
    }

    m_prevTotal = total;
    m_prevIdle = idle;
}

void SysStatsService::readMemory()
{
    static const QRegularExpression wsRx(QStringLiteral(R"(\s+)"));
    QFile file(QStringLiteral("/proc/meminfo"));
    if (!file.open(QIODevice::ReadOnly | QIODevice::Text)) return;

    qulonglong totalKb = 0;
    qulonglong availKb = 0;

    QTextStream in(&file);
    while (!in.atEnd()) {
        const QString line = in.readLine();
        if (line.startsWith(QStringLiteral("MemTotal:"))) {
            totalKb = line.section(wsRx, 1, 1).toULongLong();
        } else if (line.startsWith(QStringLiteral("MemAvailable:"))) {
            availKb = line.section(wsRx, 1, 1).toULongLong();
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
    if (m_cpuThermalPath.isEmpty()) {
        m_temperatureC = -1.0;
        return;
    }

    QFile tempFile(m_cpuThermalPath);
    if (!tempFile.open(QIODevice::ReadOnly | QIODevice::Text)) {
        m_temperatureC = -1.0;
        return;
    }
    bool ok = false;
    const double milliC = QString::fromLatin1(tempFile.readAll()).trimmed().toDouble(&ok);
    if (ok && milliC > 0.0 && milliC < 150000.0) {
        m_temperatureC = milliC / 1000.0;
    } else {
        m_temperatureC = -1.0;
    }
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

void SysStatsService::readSelfRss()
{
    QFile file(QStringLiteral("/proc/self/statm"));
    if (!file.open(QIODevice::ReadOnly | QIODevice::Text)) return;
    const QList<QByteArray> parts = file.readLine().trimmed().split(' ');
    if (parts.size() < 2) return;
    bool ok = false;
    const qulonglong residentPages = parts.at(1).toULongLong(&ok);
    if (!ok) return;
    const long pageSize = ::sysconf(_SC_PAGESIZE);
    if (pageSize <= 0) return;
    m_rssMemoryMb = static_cast<double>(residentPages) * static_cast<double>(pageSize) / (1024.0 * 1024.0);
}

} // namespace krane
