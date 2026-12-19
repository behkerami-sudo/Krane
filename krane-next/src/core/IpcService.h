#pragma once

#include <QLocalServer>
#include <QObject>
#include <QString>

namespace krane {

class IpcService : public QObject {
    Q_OBJECT

public:
    explicit IpcService(QObject *parent = nullptr);
    ~IpcService() override;

    static QString socketName();
    static bool isServerRunning();
    static bool sendCommand(const QString &command);

    bool startServer();
    QString lastError() const { return m_lastError; }

signals:
    void commandReceived(const QString &command);

private:
    void handleConnection();

    QLocalServer m_server;
    QString m_lastError;
};

} // namespace krane
