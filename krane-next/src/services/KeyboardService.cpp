#include "KeyboardService.h"

#include <QDBusConnection>
#include <QDBusInterface>
#include <QDBusReply>
#include <QStandardPaths>

namespace krane {

KeyboardService::KeyboardService(QObject *parent)
    : QObject(parent)
{
    detectBackend();
}

KeyboardService::~KeyboardService()
{
    if (m_process && m_process->state() != QProcess::NotRunning) {
        m_process->terminate();
        if (!m_process->waitForFinished(500)) {
            m_process->kill();
        }
    }
}

void KeyboardService::setError(const QString &msg)
{
    if (m_lastError == msg) return;
    m_lastError = msg;
    emit errorChanged();
}

void KeyboardService::setCustomCommand(const QString &command)
{
    m_customCommand = command.trimmed();
    detectBackend();
}

void KeyboardService::detectBackend()
{
    m_isOnboard = false;
    m_binary.clear();
    m_backendName.clear();

    if (!m_customCommand.isEmpty()) {
        const QStringList parts = QProcess::splitCommand(m_customCommand);
        if (!parts.isEmpty() && !QStandardPaths::findExecutable(parts.first()).isEmpty()) {
            m_binary = m_customCommand;
            m_backendName = parts.first();
            m_available = true;
            setError(QString());
            emit stateChanged();
            return;
        }
    }

    const QString onboard = QStandardPaths::findExecutable(QStringLiteral("onboard"));
    if (!onboard.isEmpty()) {
        m_binary = onboard;
        m_isOnboard = true;
        m_backendName = QStringLiteral("Onboard");
        m_available = true;
        setError(QString());
        emit stateChanged();
        return;
    }

    static const QStringList candidates = {
        QStringLiteral("matchbox-keyboard"),
        QStringLiteral("florence"),
        QStringLiteral("maliit-keyboard"),
        QStringLiteral("kvkbd"),
    };
    for (const QString &cand : candidates) {
        const QString found = QStandardPaths::findExecutable(cand);
        if (!found.isEmpty()) {
            m_binary = found;
            m_backendName = cand;
            m_available = true;
            setError(QString());
            emit stateChanged();
            return;
        }
    }

    m_available = false;
    m_backendName = QStringLiteral("Not installed");
    emit stateChanged();
}

bool KeyboardService::callOnboardDbus(const QString &method)
{
    QDBusInterface iface(
        QStringLiteral("org.onboard.Onboard"),
        QStringLiteral("/org/onboard/Onboard/Keyboard"),
        QStringLiteral("org.onboard.Onboard.Keyboard"),
        QDBusConnection::sessionBus()
    );
    if (!iface.isValid()) return false;
    const QDBusReply<void> reply = iface.call(method);
    return reply.isValid();
}

void KeyboardService::show()
{
    if (!m_available) {
        setError(QStringLiteral("No on-screen keyboard found (install onboard or matchbox-keyboard)"));
        return;
    }
    setError(QString());

    if (m_isOnboard && callOnboardDbus(QStringLiteral("Show"))) {
        m_visible = true;
        emit stateChanged();
        return;
    }

    if (m_process && m_process->state() != QProcess::NotRunning) {
        m_visible = true;
        emit stateChanged();
        return;
    }

    const QStringList parts = QProcess::splitCommand(m_binary);
    if (parts.isEmpty()) {
        setError(QStringLiteral("Invalid keyboard command"));
        return;
    }

    m_process = new QProcess(this);
    connect(m_process, &QProcess::errorOccurred, this, [this](QProcess::ProcessError) {
        setError(QStringLiteral("Failed to launch %1").arg(m_backendName));
        m_visible = false;
        emit stateChanged();
    });
    connect(m_process, QOverload<int, QProcess::ExitStatus>::of(&QProcess::finished),
            this, [this](int, QProcess::ExitStatus) {
        m_visible = false;
        m_process->deleteLater();
        m_process = nullptr;
        emit stateChanged();
    });
    m_process->start(parts.first(), parts.mid(1));
    m_visible = true;
    emit stateChanged();
}

void KeyboardService::hide()
{
    if (m_isOnboard && callOnboardDbus(QStringLiteral("Hide"))) {
        m_visible = false;
        emit stateChanged();
        return;
    }
    if (m_process && m_process->state() != QProcess::NotRunning) {
        m_process->terminate();
    }
    m_visible = false;
    emit stateChanged();
}

void KeyboardService::toggle()
{
    if (!m_available) {
        detectBackend();
        if (!m_available) {
            setError(QStringLiteral("No on-screen keyboard found (install onboard or matchbox-keyboard)"));
            return;
        }
    }

    if (m_isOnboard && callOnboardDbus(QStringLiteral("ToggleVisible"))) {
        QDBusInterface iface(
            QStringLiteral("org.onboard.Onboard"),
            QStringLiteral("/org/onboard/Onboard/Keyboard"),
            QStringLiteral("org.onboard.Onboard.Keyboard"),
            QDBusConnection::sessionBus()
        );
        m_visible = iface.isValid() ? iface.property("Visible").toBool() : !m_visible;
        setError(QString());
        emit stateChanged();
        return;
    }

    if (m_visible) {
        hide();
    } else {
        show();
    }
}

} // namespace krane
