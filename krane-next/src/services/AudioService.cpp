#include "AudioService.h"

#include <QProcess>
#include <QRegularExpression>
#include <QStandardPaths>
#include <cmath>

namespace krane {

AudioService::AudioService(QObject *parent)
    : QObject(parent)
{
    m_available = detectBackend();
    if (!m_available) {
        setError(QStringLiteral("No audio backend found (install wireplumber or libpulse)"));
    }

    m_debounceTimer.setSingleShot(true);
    m_debounceTimer.setInterval(50);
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

    // Relaxed background poll (10s) to save CPU/battery on MT8183;
    // Control Center triggers an immediate refresh whenever opened.
    m_pollTimer.setInterval(10000);
    connect(&m_pollTimer, &QTimer::timeout, this, &AudioService::refresh);

    refresh();
    if (m_available) {
        m_pollTimer.start();
    }
}

AudioService::~AudioService() = default;

void AudioService::setError(const QString &msg)
{
    if (m_lastError == msg) return;
    m_lastError = msg;
    emit errorChanged();
}

QString AudioService::backendName() const
{
    if (m_useWpctl) return QStringLiteral("PipeWire / WirePlumber (wpctl)");
    if (m_usePactl) return QStringLiteral("PipeWire Pulse (pactl)");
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

void AudioService::queryEndpointAsync(bool isSource)
{
    bool &busyFlag = isSource ? m_sourceQueryBusy : m_sinkQueryBusy;
    if (busyFlag || !m_available) return;
    busyFlag = true;

    const QString wpTarget = isSource ? QStringLiteral("@DEFAULT_AUDIO_SOURCE@") : QStringLiteral("@DEFAULT_AUDIO_SINK@");
    const QString paKind = isSource ? QStringLiteral("source") : QStringLiteral("sink");
    const QString paTarget = isSource ? QStringLiteral("@DEFAULT_SOURCE@") : QStringLiteral("@DEFAULT_SINK@");

    if (m_useWpctl) {
        auto *proc = new QProcess(this);
        connect(proc, &QProcess::errorOccurred, this, [this, proc, isSource](QProcess::ProcessError) {
            (isSource ? m_sourceQueryBusy : m_sinkQueryBusy) = false;
            setError(QStringLiteral("Failed to execute wpctl"));
            proc->deleteLater();
        });
        connect(proc, QOverload<int, QProcess::ExitStatus>::of(&QProcess::finished),
                this, [this, proc, isSource](int exitCode, QProcess::ExitStatus) {
            (isSource ? m_sourceQueryBusy : m_sinkQueryBusy) = false;
            const QString out = QString::fromUtf8(proc->readAllStandardOutput()).trimmed();
            const QString err = QString::fromUtf8(proc->readAllStandardError()).trimmed();
            proc->deleteLater();

            if (exitCode != 0) {
                if (!err.isEmpty()) setError(err);
                return;
            }
            static const QRegularExpression rx(QStringLiteral(R"(Volume:\s*([0-9]+(?:\.[0-9]+)?))"));
            const auto m = rx.match(out);
            if (!m.hasMatch()) return;

            const int pct = qBound(0, static_cast<int>(std::lround(m.captured(1).toDouble() * 100.0)), 150);
            const bool mut = out.contains(QStringLiteral("[MUTED]"), Qt::CaseInsensitive);
            bool changed = false;
            if (isSource) {
                if (pct != m_micVolume || mut != m_micMuted) {
                    m_micVolume = qMin(100, pct);
                    m_micMuted = mut;
                    changed = true;
                }
            } else {
                if (pct != m_volume || mut != m_muted) {
                    m_volume = pct;
                    m_muted = mut;
                    changed = true;
                }
            }
            if (changed) emit stateChanged();
            setError(QString());
        });
        proc->start(QStringLiteral("wpctl"), {QStringLiteral("get-volume"), wpTarget});
        return;
    }

    if (m_usePactl) {
        auto *volProc = new QProcess(this);
        connect(volProc, &QProcess::errorOccurred, this, [this, volProc, isSource](QProcess::ProcessError) {
            (isSource ? m_sourceQueryBusy : m_sinkQueryBusy) = false;
            setError(QStringLiteral("Failed to execute pactl"));
            volProc->deleteLater();
        });
        connect(volProc, QOverload<int, QProcess::ExitStatus>::of(&QProcess::finished),
                this, [this, volProc, isSource, paKind, paTarget](int exitCode, QProcess::ExitStatus) {
            const QString volOut = QString::fromUtf8(volProc->readAllStandardOutput());
            volProc->deleteLater();
            if (exitCode != 0) {
                (isSource ? m_sourceQueryBusy : m_sinkQueryBusy) = false;
                return;
            }
            static const QRegularExpression rx(QStringLiteral(R"((\d+)%)"));
            const auto m = rx.match(volOut);
            if (!m.hasMatch()) {
                (isSource ? m_sourceQueryBusy : m_sinkQueryBusy) = false;
                return;
            }
            const int pct = qBound(0, m.captured(1).toInt(), 150);

            auto *muteProc = new QProcess(this);
            connect(muteProc, QOverload<int, QProcess::ExitStatus>::of(&QProcess::finished),
                    this, [this, muteProc, isSource, pct](int mExit, QProcess::ExitStatus) {
                (isSource ? m_sourceQueryBusy : m_sinkQueryBusy) = false;
                const bool mut = (mExit == 0) &&
                    QString::fromUtf8(muteProc->readAllStandardOutput()).contains(QStringLiteral("yes"), Qt::CaseInsensitive);
                muteProc->deleteLater();
                bool changed = false;
                if (isSource) {
                    if (pct != m_micVolume || mut != m_micMuted) {
                        m_micVolume = qMin(100, pct);
                        m_micMuted = mut;
                        changed = true;
                    }
                } else {
                    if (pct != m_volume || mut != m_muted) {
                        m_volume = pct;
                        m_muted = mut;
                        changed = true;
                    }
                }
                if (changed) emit stateChanged();
            });
            muteProc->start(QStringLiteral("pactl"), {QStringLiteral("get-%1-mute").arg(paKind), paTarget});
        });
        volProc->start(QStringLiteral("pactl"), {QStringLiteral("get-%1-volume").arg(paKind), paTarget});
    }
}

void AudioService::refresh()
{
    if (!m_available) return;
    queryEndpointAsync(false);
    queryEndpointAsync(true);
}

void AudioService::writeVolume(const QString &target, int percent)
{
    const int clamped = qBound(0, percent, 150);
    auto *proc = new QProcess(this);
    const bool isSource = target.contains(QStringLiteral("SOURCE"));

    connect(proc, &QProcess::errorOccurred, this, [this, proc](QProcess::ProcessError) {
        setError(QStringLiteral("Failed to set audio volume"));
        proc->deleteLater();
        refresh();
    });
    connect(proc, QOverload<int, QProcess::ExitStatus>::of(&QProcess::finished),
            this, [this, proc](int exitCode, QProcess::ExitStatus) {
        const QString err = QString::fromUtf8(proc->readAllStandardError()).trimmed();
        proc->deleteLater();
        if (exitCode != 0) {
            setError(err.isEmpty() ? QStringLiteral("Audio volume change rejected") : err);
            refresh();
        } else {
            setError(QString());
        }
    });

    if (m_useWpctl) {
        const QString arg = QString::number(static_cast<double>(clamped) / 100.0, 'f', 2);
        proc->start(QStringLiteral("wpctl"), {QStringLiteral("set-volume"), QStringLiteral("-l"), QStringLiteral("1.5"), target, arg});
    } else if (m_usePactl) {
        proc->start(
            QStringLiteral("pactl"),
            {isSource ? QStringLiteral("set-source-volume") : QStringLiteral("set-sink-volume"),
             isSource ? QStringLiteral("@DEFAULT_SOURCE@") : QStringLiteral("@DEFAULT_SINK@"),
             QStringLiteral("%1%").arg(clamped)}
        );
    } else {
        proc->deleteLater();
    }
}

void AudioService::writeMute(const QString &target, bool mute)
{
    auto *proc = new QProcess(this);
    const bool isSource = target.contains(QStringLiteral("SOURCE"));

    connect(proc, &QProcess::errorOccurred, this, [this, proc](QProcess::ProcessError) {
        setError(QStringLiteral("Failed to toggle audio mute"));
        proc->deleteLater();
        refresh();
    });
    connect(proc, QOverload<int, QProcess::ExitStatus>::of(&QProcess::finished),
            this, [this, proc](int exitCode, QProcess::ExitStatus) {
        const QString err = QString::fromUtf8(proc->readAllStandardError()).trimmed();
        proc->deleteLater();
        if (exitCode != 0) {
            setError(err.isEmpty() ? QStringLiteral("Audio mute toggle rejected") : err);
            refresh();
        } else {
            setError(QString());
        }
    });

    if (m_useWpctl) {
        proc->start(QStringLiteral("wpctl"), {QStringLiteral("set-mute"), target, mute ? QStringLiteral("1") : QStringLiteral("0")});
    } else if (m_usePactl) {
        proc->start(
            QStringLiteral("pactl"),
            {isSource ? QStringLiteral("set-source-mute") : QStringLiteral("set-sink-mute"),
             isSource ? QStringLiteral("@DEFAULT_SOURCE@") : QStringLiteral("@DEFAULT_SINK@"),
             mute ? QStringLiteral("1") : QStringLiteral("0")}
        );
    } else {
        proc->deleteLater();
    }
}

void AudioService::setVolume(int percent)
{
    if (!m_available) {
        setError(QStringLiteral("Audio backend unavailable"));
        return;
    }
    percent = qBound(0, percent, 150);
    if (m_volume == percent) return;
    m_volume = percent;
    m_pendingVolume = percent;
    emit stateChanged();
    m_debounceTimer.start();
}

void AudioService::changeVolume(int delta)
{
    if (!m_available) {
        setError(QStringLiteral("Audio backend unavailable"));
        return;
    }
    const int next = qBound(0, m_volume + delta, 150);
    setVolume(next);
    emit osdRequested(volumeIcon(), QStringLiteral("Volume %1%").arg(next), qMin(1.0, next / 100.0));
}

void AudioService::setMuted(bool mute)
{
    if (!m_available) {
        setError(QStringLiteral("Audio backend unavailable"));
        return;
    }
    if (m_muted == mute) return;
    m_muted = mute;
    writeMute(QStringLiteral("@DEFAULT_AUDIO_SINK@"), mute);
    emit stateChanged();
}

void AudioService::toggleMute()
{
    if (!m_available) {
        setError(QStringLiteral("Audio backend unavailable"));
        return;
    }
    setMuted(!m_muted);
    emit osdRequested(
        volumeIcon(),
        m_muted ? QStringLiteral("Audio Muted") : QStringLiteral("Volume %1%").arg(m_volume),
        m_muted ? 0.0 : qMin(1.0, m_volume / 100.0)
    );
}

void AudioService::setMicVolume(int percent)
{
    if (!m_available) return;
    percent = qBound(0, percent, 100);
    if (m_micVolume == percent) return;
    m_micVolume = percent;
    m_pendingMicVolume = percent;
    emit stateChanged();
    m_debounceTimer.start();
}

void AudioService::setMicMuted(bool mute)
{
    if (!m_available || m_micMuted == mute) return;
    m_micMuted = mute;
    writeMute(QStringLiteral("@DEFAULT_AUDIO_SOURCE@"), mute);
    emit stateChanged();
}

void AudioService::toggleMicMute()
{
    setMicMuted(!m_micMuted);
}

} // namespace krane
