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
            writeBacklight(m_pendingPercent);
            m_pendingPercent = -1;
        }
    });

    m_available = discoverBacklight();
    refresh();
}

bool BrightnessService::discoverBacklight()
{
    QDir dir(QStringLiteral("/sys/class/backlight"));
    if (!dir.exists()) return false;

    const QStringList entries = dir.entryList(QDir::Dirs | QDir::NoDotAndDotDot, QDir::Name);
    if (entries.isEmpty()) return false;

    m_deviceName = entries.first();
    m_devicePath = dir.filePath(m_deviceName);

    QFile maxFile(m_devicePath + QStringLiteral("/max_brightness"));
    if (!maxFile.open(QIODevice::ReadOnly | QIODevice::Text)) return false;
    bool ok = false;
    const int maxVal = QString::fromLatin1(maxFile.readAll()).trimmed().toInt(&ok);
    if (!ok || maxVal <= 0) return false;
    m_maxBrightness = maxVal;
    return true;
}

void BrightnessService::refresh()
{
    if (!m_available) return;
    QFile curFile(m_devicePath + QStringLiteral("/brightness"));
    if (!curFile.open(QIODevice::ReadOnly | QIODevice::Text)) return;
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
    const uint rawTarget = static_cast<uint>(qBound(1, static_cast<int>(std::lround((percent / 100.0) * m_maxBrightness)), m_maxBrightness));

    // Preferred unprivileged path: systemd-logind Session.SetBrightness
    QDBusInterface session(
        QStringLiteral("org.freedesktop.login1"),
        QStringLiteral("/org/freedesktop/login1/session/auto"),
        QStringLiteral("org.freedesktop.login1.Session"),
        QDBusConnection::systemBus()
    );
    if (session.isValid()) {
        const QDBusReply<void> reply = session.call(QStringLiteral("SetBrightness"), QStringLiteral("backlight"), m_deviceName, rawTarget);
        if (reply.isValid()) {
            return true;
        }
    }

    // Fallback: direct sysfs write (when user is in video group with udev rule)
    QFile curFile(m_devicePath + QStringLiteral("/brightness"));
    if (curFile.open(QIODevice::WriteOnly | QIODevice::Truncate | QIODevice::Text)) {
        curFile.write(QByteArray::number(rawTarget));
        return true;
    }
    return false;
}

void BrightnessService::setBrightness(int percent)
{
    percent = qBound(5, percent, 100);
    if (m_brightness == percent) return;
    m_brightness = percent;
    m_pendingPercent = percent;
    emit stateChanged();
    m_debounceTimer.start();
}

void BrightnessService::changeBrightness(int delta)
{
    if (!m_available) return;
    const int next = qBound(5, m_brightness + delta, 100);
    setBrightness(next);
    emit osdRequested(QStringLiteral("display-brightness-symbolic"), QStringLiteral("Brightness %1%").arg(next), next / 100.0);
}

} // namespace krane
