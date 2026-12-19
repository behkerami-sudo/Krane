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
    static bool sendCommand(const QString &command);

    bool startServer();

signals:
    void commandReceived(const QString &command);

private:
    void handleConnection();

    QLocalServer m_server;
};

} // namespace krane
