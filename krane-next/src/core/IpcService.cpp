#include "IpcService.h"

#include <QByteArray>
#include <QDebug>
#include <QLocalSocket>
#include <QStandardPaths>
#include <memory>

namespace krane {

namespace {
constexpr qint64 kMaxIpcPayloadBytes = 4096;
}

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

bool IpcService::isServerRunning()
{
    QLocalSocket socket;
    socket.connectToServer(socketName());
    if (socket.waitForConnected(120)) {
        socket.disconnectFromServer();
        return true;
    }
    return false;
}

bool IpcService::sendCommand(const QString &command)
{
    const QByteArray payload = command.trimmed().toUtf8() + '\n';
    if (payload.size() > kMaxIpcPayloadBytes) {
        return false;
    }

    QLocalSocket socket;
    socket.connectToServer(socketName());
    if (!socket.waitForConnected(350)) {
        return false;
    }
    if (socket.write(payload) != payload.size()) {
        socket.abort();
        return false;
    }
    socket.flush();
    const bool ok = socket.waitForBytesWritten(350);
    socket.disconnectFromServer();
    return ok;
}

bool IpcService::startServer()
{
    const QString name = socketName();
    if (isServerRunning()) {
        m_lastError = QStringLiteral("Another Krane Next instance is already running");
        return false;
    }

    QLocalServer::removeServer(name);
    m_server.setSocketOptions(QLocalServer::UserAccessOption);
    if (!m_server.listen(name)) {
        m_lastError = m_server.errorString();
        qWarning() << "KraneNext IpcService: failed to listen on" << name << ":" << m_lastError;
        return false;
    }
    m_lastError.clear();
    return true;
}

void IpcService::handleConnection()
{
    while (QLocalSocket *client = m_server.nextPendingConnection()) {
        auto buffer = std::make_shared<QByteArray>();
        connect(client, &QLocalSocket::readyRead, this, [this, client, buffer]() {
            const qint64 available = client->bytesAvailable();
            if (buffer->size() + available > kMaxIpcPayloadBytes) {
                qWarning() << "KraneNext IpcService: dropping oversized IPC payload";
                client->abort();
                return;
            }
            buffer->append(client->readAll());
            int nl = -1;
            while ((nl = buffer->indexOf('\n')) >= 0) {
                const QString cmd = QString::fromUtf8(buffer->left(nl).trimmed());
                buffer->remove(0, nl + 1);
                if (!cmd.isEmpty()) {
                    emit commandReceived(cmd);
                }
            }
        });
        connect(client, &QLocalSocket::disconnected, this, [this, client, buffer]() {
            const QString tail = QString::fromUtf8(buffer->trimmed());
            if (!tail.isEmpty()) {
                emit commandReceived(tail);
            }
            client->deleteLater();
        });
    }
}

} // namespace krane
