#pragma once

#include <QObject>
#include <QString>
#include <QTimer>

namespace krane {

class AudioService : public QObject {
    Q_OBJECT

    Q_PROPERTY(bool available READ available NOTIFY stateChanged)
    Q_PROPERTY(int volume READ volume WRITE setVolume NOTIFY stateChanged)
    Q_PROPERTY(bool muted READ muted WRITE setMuted NOTIFY stateChanged)
    Q_PROPERTY(int micVolume READ micVolume WRITE setMicVolume NOTIFY stateChanged)
    Q_PROPERTY(bool micMuted READ micMuted WRITE setMicMuted NOTIFY stateChanged)
    Q_PROPERTY(QString volumeIcon READ volumeIcon NOTIFY stateChanged)
    Q_PROPERTY(QString backendName READ backendName CONSTANT)

public:
    explicit AudioService(QObject *parent = nullptr);
    ~AudioService() override;

    bool available() const { return m_available; }
    int volume() const { return m_volume; }
    bool muted() const { return m_muted; }
    int micVolume() const { return m_micVolume; }
    bool micMuted() const { return m_micMuted; }
    QString volumeIcon() const;
    QString backendName() const;

    Q_INVOKABLE void refresh();
    Q_INVOKABLE void setVolume(int percent);
    Q_INVOKABLE void changeVolume(int delta);
    Q_INVOKABLE void setMuted(bool mute);
    Q_INVOKABLE void toggleMute();
    Q_INVOKABLE void setMicVolume(int percent);
    Q_INVOKABLE void setMicMuted(bool mute);
    Q_INVOKABLE void toggleMicMute();

signals:
    void stateChanged();
    void osdRequested(const QString &icon, const QString &label, double normalized);

private:
    bool detectBackend();
    bool readEndpoint(const QString &target, int &outPercent, bool &outMuted) const;
    void writeVolume(const QString &target, int percent);
    void writeMute(const QString &target, bool mute);

    bool m_available = false;
    bool m_useWpctl = false;
    bool m_usePactl = false;
    int m_volume = 50;
    bool m_muted = false;
    int m_micVolume = 70;
    bool m_micMuted = false;

    QTimer m_pollTimer;
    QTimer m_debounceTimer;
    int m_pendingVolume = -1;
    int m_pendingMicVolume = -1;
};

} // namespace krane
