#include "AudioService.h"

#include <QProcess>
#include <QRegularExpression>
#include <QStandardPaths>
#include <cmath>

#ifdef KRANE_HAVE_PIPEWIRE
#include <pipewire/pipewire.h>
#endif

namespace krane {

AudioService::AudioService(QObject *parent)
    : QObject(parent)
{
#ifdef KRANE_HAVE_PIPEWIRE
    pw_init(nullptr, nullptr);
#endif
    m_available = detectBackend();

    m_debounceTimer.setSingleShot(true);
    m_debounceTimer.setInterval(45);
    connect(&m_debounceTimer, &QTimer::timeout, this, [this]() {
        if (m_pendingVolume >= 0) {
            writeVolume(QStringLiteral("@DEFAULT_AUDIO_SINK@"), m_pendingVolume);
            m_pendingVolume = -1;
        }
        if (m_pendingMicVolume >= 0) {
            writeVolume(QStringLiteral("@DEFAULT_AUDIO_SOURCE@"), m_pendingMicVolume);
            m_pendingMicVolume = -1;
        }
    });

    m_pollTimer.setInterval(2500);
    connect(&m_pollTimer, &QTimer::timeout, this, &AudioService::refresh);

    refresh();
    m_pollTimer.start();
}

AudioService::~AudioService()
{
#ifdef KRANE_HAVE_PIPEWIRE
    pw_deinit();
#endif
}

QString AudioService::backendName() const
{
    if (m_useWpctl) return QStringLiteral("PipeWire / WirePlumber");
    if (m_usePactl) return QStringLiteral("PipeWire Pulse");
    return QStringLiteral("Unavailable");
}

QString AudioService::volumeIcon() const
{
    if (m_muted || m_volume <= 0) return QStringLiteral("audio-volume-muted");
    if (m_volume < 34) return QStringLiteral("audio-volume-low");
    if (m_volume < 67) return QStringLiteral("audio-volume-medium");
    return QStringLiteral("audio-volume-high");
}

bool AudioService::detectBackend()
{
    m_useWpctl = !QStandardPaths::findExecutable(QStringLiteral("wpctl")).isEmpty();
    m_usePactl = !m_useWpctl && !QStandardPaths::findExecutable(QStringLiteral("pactl")).isEmpty();
    return m_useWpctl || m_usePactl;
}

bool AudioService::readEndpoint(const QString &target, int &outPercent, bool &outMuted) const
{
    if (m_useWpctl) {
        QProcess proc;
        proc.start(QStringLiteral("wpctl"), {QStringLiteral("get-volume"), target});
        if (!proc.waitForFinished(600) || proc.exitCode() != 0) return false;
        const QString out = QString::fromUtf8(proc.readAllStandardOutput()).trimmed();
        // Example: "Volume: 0.65 [MUTED]"
        const QRegularExpression rx(QStringLiteral(R"(Volume:\s*([0-9]+(?:\.[0-9]+)?))"));
        const auto m = rx.match(out);
        if (!m.hasMatch()) return false;
        outPercent = qBound(0, static_cast<int>(std::lround(m.captured(1).toDouble() * 100.0)), 150);
        outMuted = out.contains(QStringLiteral("[MUTED]"), Qt::CaseInsensitive);
        return true;
    }

    if (m_usePactl) {
        const bool isSource = target.contains(QStringLiteral("SOURCE"));
        const QString kind = isSource ? QStringLiteral("source") : QStringLiteral("sink");
        const QString defaultDev = isSource ? QStringLiteral("@DEFAULT_SOURCE@") : QStringLiteral("@DEFAULT_SINK@");

        QProcess volProc;
        volProc.start(QStringLiteral("pactl"), {QStringLiteral("get-%1-volume").arg(kind), defaultDev});
        if (!volProc.waitForFinished(600) || volProc.exitCode() != 0) return false;
        const QString volOut = QString::fromUtf8(volProc.readAllStandardOutput());
        const QRegularExpression rx(QStringLiteral(R"((\d+)%)"));
        const auto m = rx.match(volOut);
        if (!m.hasMatch()) return false;
        outPercent = qBound(0, m.captured(1).toInt(), 150);

        QProcess muteProc;
        muteProc.start(QStringLiteral("pactl"), {QStringLiteral("get-%1-mute").arg(kind), defaultDev});
        if (muteProc.waitForFinished(600) && muteProc.exitCode() == 0) {
            outMuted = QString::fromUtf8(muteProc.readAllStandardOutput()).contains(QStringLiteral("yes"), Qt::CaseInsensitive);
        }
        return true;
    }

    return false;
}

void AudioService::refresh()
{
    if (!m_available) return;
    int vol = m_volume;
    bool mut = m_muted;
    int micVol = m_micVolume;
    bool micMut = m_micMuted;

    bool changed = false;
    if (readEndpoint(QStringLiteral("@DEFAULT_AUDIO_SINK@"), vol, mut)) {
        if (vol != m_volume || mut != m_muted) {
            m_volume = vol;
            m_muted = mut;
            changed = true;
        }
    }
    if (readEndpoint(QStringLiteral("@DEFAULT_AUDIO_SOURCE@"), micVol, micMut)) {
        if (micVol != m_micVolume || micMut != m_micMuted) {
            m_micVolume = micVol;
            m_micMuted = micMut;
            changed = true;
        }
    }
    if (changed) {
        emit stateChanged();
    }
}

void AudioService::writeVolume(const QString &target, int percent)
{
    const int clamped = qBound(0, percent, 150);
    if (m_useWpctl) {
        const QString arg = QString::number(static_cast<double>(clamped) / 100.0, 'f', 2);
        QProcess::startDetached(QStringLiteral("wpctl"), {QStringLiteral("set-volume"), QStringLiteral("-l"), QStringLiteral("1.5"), target, arg});
    } else if (m_usePactl) {
        const bool isSource = target.contains(QStringLiteral("SOURCE"));
        QProcess::startDetached(
            QStringLiteral("pactl"),
            {isSource ? QStringLiteral("set-source-volume") : QStringLiteral("set-sink-volume"),
             isSource ? QStringLiteral("@DEFAULT_SOURCE@") : QStringLiteral("@DEFAULT_SINK@"),
             QStringLiteral("%1%").arg(clamped)}
        );
    }
}

void AudioService::writeMute(const QString &target, bool mute)
{
    if (m_useWpctl) {
        QProcess::startDetached(QStringLiteral("wpctl"), {QStringLiteral("set-mute"), target, mute ? QStringLiteral("1") : QStringLiteral("0")});
    } else if (m_usePactl) {
        const bool isSource = target.contains(QStringLiteral("SOURCE"));
        QProcess::startDetached(
            QStringLiteral("pactl"),
            {isSource ? QStringLiteral("set-source-mute") : QStringLiteral("set-sink-mute"),
             isSource ? QStringLiteral("@DEFAULT_SOURCE@") : QStringLiteral("@DEFAULT_SINK@"),
             mute ? QStringLiteral("1") : QStringLiteral("0")}
        );
    }
}

void AudioService::setVolume(int percent)
{
    percent = qBound(0, percent, 150);
    if (m_volume == percent) return;
    m_volume = percent;
    m_pendingVolume = percent;
    emit stateChanged();
    m_debounceTimer.start();
}

void AudioService::changeVolume(int delta)
{
    const int next = qBound(0, m_volume + delta, 150);
    setVolume(next);
    emit osdRequested(volumeIcon(), QStringLiteral("Volume %1%").arg(next), qMin(1.0, next / 100.0));
}

void AudioService::setMuted(bool mute)
{
    if (m_muted == mute) return;
    m_muted = mute;
    writeMute(QStringLiteral("@DEFAULT_AUDIO_SINK@"), mute);
    emit stateChanged();
}

void AudioService::toggleMute()
{
    setMuted(!m_muted);
    emit osdRequested(
        volumeIcon(),
        m_muted ? QStringLiteral("Audio Muted") : QStringLiteral("Volume %1%").arg(m_volume),
        m_muted ? 0.0 : qMin(1.0, m_volume / 100.0)
    );
}

void AudioService::setMicVolume(int percent)
{
    percent = qBound(0, percent, 100);
    if (m_micVolume == percent) return;
    m_micVolume = percent;
    m_pendingMicVolume = percent;
    emit stateChanged();
    m_debounceTimer.start();
}

void AudioService::setMicMuted(bool mute)
{
    if (m_micMuted == mute) return;
    m_micMuted = mute;
    writeMute(QStringLiteral("@DEFAULT_AUDIO_SOURCE@"), mute);
    emit stateChanged();
}

void AudioService::toggleMicMute()
{
    setMicMuted(!m_micMuted);
}

} // namespace krane
