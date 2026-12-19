#include "MprisService.h"

#include <QDBusArgument>
#include <QDBusConnection>
#include <QDBusConnectionInterface>
#include <QDBusInterface>
#include <QDBusPendingCall>
#include <QDBusReply>
#include <QTimer>
#include <QVariantMap>

namespace krane {

MprisService::MprisService(QObject *parent)
    : QObject(parent)
{
    m_refreshTimer.setSingleShot(true);
    m_refreshTimer.setInterval(120);
    connect(&m_refreshTimer, &QTimer::timeout, this, &MprisService::refresh);

    subscribeSignals();
    refresh();
}

void MprisService::subscribeSignals()
{
    QDBusConnection bus = QDBusConnection::sessionBus();
    if (!bus.isConnected()) return;

    // Watch player appearance/exit and MPRIS property updates (zero idle polling!)
    bus.connect(
        QStringLiteral("org.freedesktop.DBus"),
        QStringLiteral("/org/freedesktop/DBus"),
        QStringLiteral("org.freedesktop.DBus"),
        QStringLiteral("NameOwnerChanged"),
        this,
        SLOT(onNameOwnerChanged(QString,QString,QString))
    );
    bus.connect(
        QString(),
        QStringLiteral("/org/mpris/MediaPlayer2"),
        QStringLiteral("org.freedesktop.DBus.Properties"),
        QStringLiteral("PropertiesChanged"),
        this,
        SLOT(onMprisPropertiesChanged(QString,QVariantMap,QStringList))
    );
}

void MprisService::scheduleRefresh()
{
    if (!m_refreshTimer.isActive()) {
        m_refreshTimer.start();
    }
}

void MprisService::onNameOwnerChanged(const QString &name, const QString &, const QString &)
{
    if (name.startsWith(QStringLiteral("org.mpris.MediaPlayer2."))) {
        scheduleRefresh();
    }
}

void MprisService::onMprisPropertiesChanged(const QString &interface, const QVariantMap &, const QStringList &)
{
    if (interface == QStringLiteral("org.mpris.MediaPlayer2.Player") ||
        interface == QStringLiteral("org.mpris.MediaPlayer2")) {
        scheduleRefresh();
    }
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
        player.setTimeout(250);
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
            m_canGoNext = false;
            m_canGoPrevious = false;
            emit stateChanged();
        }
        return;
    }

    const QString oldSvc = m_activeService;
    const QString oldPlayer = m_playerName;
    const QString oldStatus = m_playbackStatus;
    const QString oldTitle = m_title;
    const QString oldArtist = m_artist;
    const QString oldAlbum = m_album;
    const QString oldArt = m_artUrl;
    const bool oldNext = m_canGoNext;
    const bool oldPrev = m_canGoPrevious;

    m_activeService = chosen;
    QDBusInterface root(
        chosen,
        QStringLiteral("/org/mpris/MediaPlayer2"),
        QStringLiteral("org.mpris.MediaPlayer2"),
        bus
    );
    root.setTimeout(250);
    QDBusInterface player(
        chosen,
        QStringLiteral("/org/mpris/MediaPlayer2"),
        QStringLiteral("org.mpris.MediaPlayer2.Player"),
        bus
    );
    player.setTimeout(250);

    const QString identity = root.property("Identity").toString();
    m_playerName = identity.isEmpty() ? chosen.section(QLatin1Char('.'), 3) : identity;
    m_playbackStatus = player.property("PlaybackStatus").toString();
    m_canGoNext = player.property("CanGoNext").isValid() ? player.property("CanGoNext").toBool() : true;
    m_canGoPrevious = player.property("CanGoPrevious").isValid() ? player.property("CanGoPrevious").toBool() : true;

    const QVariant metaVar = player.property("Metadata");
    QVariantMap meta;
    if (metaVar.canConvert<QDBusArgument>()) {
        meta = qdbus_cast<QVariantMap>(metaVar.value<QDBusArgument>());
    } else {
        meta = metaVar.toMap();
    }

    m_title = meta.value(QStringLiteral("xesam:title")).toString();
    const QStringList artists = meta.value(QStringLiteral("xesam:artist")).toStringList();
    m_artist = artists.join(QStringLiteral(", "));
    m_album = meta.value(QStringLiteral("xesam:album")).toString();
    m_artUrl = meta.value(QStringLiteral("mpris:artUrl")).toString();

    if (m_activeService != oldSvc || m_playerName != oldPlayer ||
        m_playbackStatus != oldStatus || m_title != oldTitle ||
        m_artist != oldArtist || m_album != oldAlbum || m_artUrl != oldArt ||
        m_canGoNext != oldNext || m_canGoPrevious != oldPrev) {
        emit stateChanged();
    }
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
void MprisService::next() { if (m_canGoNext) callPlayerMethod(QStringLiteral("Next")); }
void MprisService::previous() { if (m_canGoPrevious) callPlayerMethod(QStringLiteral("Previous")); }

} // namespace krane
