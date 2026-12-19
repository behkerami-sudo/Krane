#include "BrightnessService.h"

#include <QDBusConnection>
#include <QDBusInterface>
#include <QDBusReply>
#include <QDir>
#include <QFile>
#include <cmath>

namespace krane {

BrightnessService::BrightnessService(QObject *parent)
    : QObject(parent)
{
    m_debounceTimer.setSingleShot(true);
    m_debounceTimer.setInterval(40);
    connect(&m_debounceTimer, &QTimer::timeout, this, [this]() {
        if (m_pendingPercent >= 0) {
            const int target = m_pendingPercent;
            m_pendingPercent = -1;
            if (!writeBacklight(target)) {
                // Restore real hardware brightness so slider never lies
                refresh();
            }
        }
    });

    m_available = discoverBacklight();
    refresh();
}

void BrightnessService::setError(const QString &msg)
{
    if (m_lastError == msg) return;
    m_lastError = msg;
    emit errorChanged();
}

bool BrightnessService::discoverBacklight()
{
    QDir dir(QStringLiteral("/sys/class/backlight"));
    if (!dir.exists()) return false;

    const QStringList entries = dir.entryList(QDir::Dirs | QDir::NoDotAndDotDot, QDir::Name);
    if (entries.isEmpty()) return false;

    // Prefer raw/platform/pwm-backlight entries (standard on MediaTek MT8183 Krane)
    int bestScore = -1;
    QString bestName;
    int bestMax = 0;

    for (const QString &name : entries) {
        const QString basePath = dir.filePath(name);
        QFile maxFile(basePath + QStringLiteral("/max_brightness"));
        if (!maxFile.open(QIODevice::ReadOnly | QIODevice::Text)) continue;
        bool ok = false;
        const int maxVal = QString::fromLatin1(maxFile.readAll()).trimmed().toInt(&ok);
        if (!ok || maxVal <= 0) continue;

        int score = 1;
        QFile typeFile(basePath + QStringLiteral("/type"));
        if (typeFile.open(QIODevice::ReadOnly | QIODevice::Text)) {
            const QString t = QString::fromLatin1(typeFile.readAll()).trimmed();
            if (t == QStringLiteral("raw")) score = 4;
            else if (t == QStringLiteral("platform")) score = 3;
            else if (t == QStringLiteral("firmware")) score = 2;
        }
        if (name.contains(QStringLiteral("backlight"), Qt::CaseInsensitive)) {
            score += 1;
        }
        if (score > bestScore) {
            bestScore = score;
            bestName = name;
            bestMax = maxVal;
        }
    }

    if (bestName.isEmpty()) return false;
    m_deviceName = bestName;
    m_devicePath = dir.filePath(bestName);
    m_maxBrightness = bestMax;
    return true;
}

void BrightnessService::refresh()
{
    if (!m_available) return;
    QFile curFile(m_devicePath + QStringLiteral("/brightness"));
    if (!curFile.open(QIODevice::ReadOnly | QIODevice::Text)) {
        curFile.setFileName(m_devicePath + QStringLiteral("/actual_brightness"));
        if (!curFile.open(QIODevice::ReadOnly | QIODevice::Text)) return;
    }
    bool ok = false;
    const int raw = QString::fromLatin1(curFile.readAll()).trimmed().toInt(&ok);
    if (!ok) return;

    const int pct = qBound(1, static_cast<int>(std::lround((static_cast<double>(raw) / m_maxBrightness) * 100.0)), 100);
    if (pct != m_brightness) {
        m_brightness = pct;
        emit stateChanged();
    }
}

bool BrightnessService::writeBacklight(int percent)
{
    if (!m_available) return false;
    const uint rawTarget = static_cast<uint>(
        qBound(1, static_cast<int>(std::lround((percent / 100.0) * m_maxBrightness)), m_maxBrightness)
    );

    QString loginErr;
    QDBusInterface session(
        QStringLiteral("org.freedesktop.login1"),
        QStringLiteral("/org/freedesktop/login1/session/auto"),
        QStringLiteral("org.freedesktop.login1.Session"),
        QDBusConnection::systemBus()
    );
    if (session.isValid()) {
        const QDBusReply<void> reply = session.call(QStringLiteral("SetBrightness"), QStringLiteral("backlight"), m_deviceName, rawTarget);
        if (reply.isValid()) {
            setError(QString());
            return true;
        }
        loginErr = reply.error().message();
    }

    QFile curFile(m_devicePath + QStringLiteral("/brightness"));
    if (curFile.open(QIODevice::WriteOnly | QIODevice::Truncate | QIODevice::Text)) {
        const QByteArray payload = QByteArray::number(rawTarget);
        if (curFile.write(payload) == payload.size()) {
            setError(QString());
            return true;
        }
    }

    setError(loginErr.isEmpty()
        ? QStringLiteral("Permission denied writing %1 (enable logind or add udev video rule)").arg(m_deviceName)
        : QStringLiteral("Brightness failed: %1").arg(loginErr));
    return false;
}

void BrightnessService::setBrightness(int percent)
{
    if (!m_available) {
        setError(QStringLiteral("No backlight device found"));
        return;
    }
    percent = qBound(2, percent, 100);
    if (m_brightness == percent) return;
    m_brightness = percent;
    m_pendingPercent = percent;
    emit stateChanged();
    m_debounceTimer.start();
}

void BrightnessService::changeBrightness(int delta)
{
    if (!m_available) {
        setError(QStringLiteral("No backlight device found"));
        return;
    }
    const int next = qBound(2, m_brightness + delta, 100);
    setBrightness(next);
    emit osdRequested(QStringLiteral("display-brightness-symbolic"), QStringLiteral("Brightness %1%").arg(next), next / 100.0);
}

} // namespace krane
