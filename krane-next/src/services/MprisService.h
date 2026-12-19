#pragma once

#include <QObject>
#include <QString>
#include <QTimer>

namespace krane {

class MprisService : public QObject {
    Q_OBJECT

    Q_PROPERTY(bool hasPlayer READ hasPlayer NOTIFY stateChanged)
    Q_PROPERTY(QString playerName READ playerName NOTIFY stateChanged)
    Q_PROPERTY(QString playbackStatus READ playbackStatus NOTIFY stateChanged)
    Q_PROPERTY(bool playing READ playing NOTIFY stateChanged)
    Q_PROPERTY(QString title READ title NOTIFY stateChanged)
    Q_PROPERTY(QString artist READ artist NOTIFY stateChanged)
    Q_PROPERTY(QString album READ album NOTIFY stateChanged)
    Q_PROPERTY(QString artUrl READ artUrl NOTIFY stateChanged)

public:
    explicit MprisService(QObject *parent = nullptr);

    bool hasPlayer() const { return !m_activeService.isEmpty(); }
    QString playerName() const { return m_playerName; }
    QString playbackStatus() const { return m_playbackStatus; }
    bool playing() const { return m_playbackStatus == QStringLiteral("Playing"); }
    QString title() const { return m_title; }
    QString artist() const { return m_artist; }
    QString album() const { return m_album; }
    QString artUrl() const { return m_artUrl; }

    Q_INVOKABLE void refresh();
    Q_INVOKABLE void playPause();
    Q_INVOKABLE void next();
    Q_INVOKABLE void previous();

signals:
    void stateChanged();

private:
    void callPlayerMethod(const QString &method);

    QString m_activeService;
    QString m_playerName;
    QString m_playbackStatus = QStringLiteral("Stopped");
    QString m_title;
    QString m_artist;
    QString m_album;
    QString m_artUrl;
    QTimer m_pollTimer;
};

} // namespace krane
