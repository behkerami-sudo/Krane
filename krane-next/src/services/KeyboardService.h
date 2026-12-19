#pragma once

#include <QObject>
#include <QProcess>
#include <QString>

namespace krane {

// Controls an X11 on-screen keyboard (onboard D-Bus preferred, falling back to
// installed tablet OSKs or user-configured command) for Lenovo Chromebook Duet.
class KeyboardService : public QObject {
    Q_OBJECT

    Q_PROPERTY(bool available READ available NOTIFY stateChanged)
    Q_PROPERTY(bool visible READ visible NOTIFY stateChanged)
    Q_PROPERTY(QString backendName READ backendName NOTIFY stateChanged)
    Q_PROPERTY(QString lastError READ lastError NOTIFY errorChanged)

public:
    explicit KeyboardService(QObject *parent = nullptr);
    ~KeyboardService() override;

    bool available() const { return m_available; }
    bool visible() const { return m_visible; }
    QString backendName() const { return m_backendName; }
    QString lastError() const { return m_lastError; }

    Q_INVOKABLE void setCustomCommand(const QString &command);
    Q_INVOKABLE void detectBackend();
    Q_INVOKABLE void toggle();
    Q_INVOKABLE void show();
    Q_INVOKABLE void hide();

signals:
    void stateChanged();
    void errorChanged();

private:
    bool callOnboardDbus(const QString &method);
    void setError(const QString &msg);

    bool m_available = false;
    bool m_visible = false;
    bool m_isOnboard = false;
    QString m_customCommand;
    QString m_binary;
    QString m_backendName;
    QString m_lastError;
    QProcess *m_process = nullptr;
};

} // namespace krane
