#include "MprisService.h"

#include <QDBusConnection>
#include <QDBusConnectionInterface>
#include <QDBusInterface>
#include <QDBusPendingCall>
#include <QDBusReply>
#include <QVariantMap>

namespace krane {

MprisService::MprisService(QObject *parent)
    : QObject(parent)
{
    m_pollTimer.setInterval(3000);
    connect(&m_pollTimer, &QTimer::timeout, this, &MprisService::refresh);
    refresh();
    m_pollTimer.start();
}

void MprisService::refresh()
{
    QDBusConnection bus = QDBusConnection::sessionBus();
    if (!bus.isConnected() || !bus.interface()) {
        return;
    }

    const QDBusReply<QStringList> namesReply = bus.interface()->registeredServiceNames();
    if (!namesReply.isValid()) return;

    QString chosen;
    for (const QString &name : namesReply.value()) {
        if (!name.startsWith(QStringLiteral("org.mpris.MediaPlayer2."))) continue;
        if (chosen.isEmpty()) chosen = name;
        QDBusInterface player(
            name,
            QStringLiteral("/org/mpris/MediaPlayer2"),
            QStringLiteral("org.mpris.MediaPlayer2.Player"),
            bus
        );
        if (player.property("PlaybackStatus").toString() == QStringLiteral("Playing")) {
            chosen = name;
            break;
        }
    }

    if (chosen.isEmpty()) {
        if (!m_activeService.isEmpty()) {
            m_activeService.clear();
            m_playerName.clear();
            m_playbackStatus = QStringLiteral("Stopped");
            m_title.clear();
            m_artist.clear();
            m_album.clear();
            m_artUrl.clear();
            emit stateChanged();
        }
        return;
    }

    m_activeService = chosen;
    QDBusInterface root(
        chosen,
        QStringLiteral("/org/mpris/MediaPlayer2"),
        QStringLiteral("org.mpris.MediaPlayer2"),
        bus
    );
    QDBusInterface player(
        chosen,
        QStringLiteral("/org/mpris/MediaPlayer2"),
        QStringLiteral("org.mpris.MediaPlayer2.Player"),
        bus
    );

    const QString identity = root.property("Identity").toString();
    m_playerName = identity.isEmpty() ? chosen.section(QLatin1Char('.'), 3) : identity;
    m_playbackStatus = player.property("PlaybackStatus").toString();

    const QVariantMap meta = player.property("Metadata").toMap();
    m_title = meta.value(QStringLiteral("xesam:title")).toString();
    const QStringList artists = meta.value(QStringLiteral("xesam:artist")).toStringList();
    m_artist = artists.join(QStringLiteral(", "));
    m_album = meta.value(QStringLiteral("xesam:album")).toString();
    m_artUrl = meta.value(QStringLiteral("mpris:artUrl")).toString();

    emit stateChanged();
}

void MprisService::callPlayerMethod(const QString &method)
{
    if (m_activeService.isEmpty()) return;
    QDBusInterface player(
        m_activeService,
        QStringLiteral("/org/mpris/MediaPlayer2"),
        QStringLiteral("org.mpris.MediaPlayer2.Player"),
        QDBusConnection::sessionBus()
    );
    player.asyncCall(method);
    QTimer::singleShot(180, this, &MprisService::refresh);
}

void MprisService::playPause() { callPlayerMethod(QStringLiteral("PlayPause")); }
void MprisService::next() { callPlayerMethod(QStringLiteral("Next")); }
void MprisService::previous() { callPlayerMethod(QStringLiteral("Previous")); }

} // namespace krane
