#include "IpcService.h"

#include <QLocalSocket>
#include <QStandardPaths>
#include <QByteArray>

namespace krane {

IpcService::IpcService(QObject *parent)
    : QObject(parent)
{
    connect(&m_server, &QLocalServer::newConnection, this, &IpcService::handleConnection);
}

IpcService::~IpcService()
{
    if (m_server.isListening()) {
        m_server.close();
    }
}

QString IpcService::socketName()
{
    const QString runtime = QStandardPaths::writableLocation(QStandardPaths::RuntimeLocation);
    if (!runtime.isEmpty()) {
        return runtime + QStringLiteral("/krane-next.sock");
    }
    return QStringLiteral("krane-next-ipc");
}

bool IpcService::sendCommand(const QString &command)
{
    QLocalSocket socket;
    socket.connectToServer(socketName());
    if (!socket.waitForConnected(250)) {
        return false;
    }
    socket.write(command.toUtf8() + '\n');
    socket.flush();
    socket.waitForBytesWritten(250);
    socket.disconnectFromServer();
    return true;
}

bool IpcService::startServer()
{
    const QString name = socketName();
    QLocalServer::removeServer(name);
    return m_server.listen(name);
}

void IpcService::handleConnection()
{
    while (QLocalSocket *client = m_server.nextPendingConnection()) {
        connect(client, &QLocalSocket::readyRead, this, [this, client]() {
            const QByteArray payload = client->readAll().trimmed();
            if (!payload.isEmpty()) {
                for (const QByteArray &line : payload.split('\n')) {
                    const QString cmd = QString::fromUtf8(line.trimmed());
                    if (!cmd.isEmpty()) {
                        emit commandReceived(cmd);
                    }
                }
            }
            client->disconnectFromServer();
        });
        connect(client, &QLocalSocket::disconnected, client, &QObject::deleteLater);
    }
}

} // namespace krane
