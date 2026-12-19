#include "ShellState.h"

namespace krane {

ShellState::ShellState(QObject *parent)
    : QObject(parent)
{
    m_osdTimer.setSingleShot(true);
    m_osdTimer.setInterval(1500);
    connect(&m_osdTimer, &QTimer::timeout, this, [this]() {
        if (!m_osdVisible) return;
        m_osdVisible = false;
        emit osdChanged();
    });
}

void ShellState::setActivePopup(const QString &popup)
{
    if (m_activePopup == popup) return;
    m_activePopup = popup;
    emit activePopupChanged();
}

void ShellState::togglePopup(const QString &popup)
{
    if (m_activePopup == popup) {
        setActivePopup(QString());
    } else {
        setActivePopup(popup);
    }
}

void ShellState::setSettingsSection(const QString &section)
{
    const QString s = section.trimmed().toLower();
    if (s.isEmpty() || m_settingsSection == s) return;
    m_settingsSection = s;
    emit settingsSectionChanged();
}

void ShellState::openSettings(const QString &section)
{
    if (!section.isEmpty()) {
        setSettingsSection(section);
    }
    setActivePopup(QStringLiteral("settings"));
}

void ShellState::closeAllPopups()
{
    setActivePopup(QString());
}

void ShellState::showOsd(const QString &icon, const QString &label, double normalizedValue)
{
    m_osdIcon = icon;
    m_osdLabel = label;
    m_osdValue = qBound(0.0, normalizedValue, 1.0);
    m_osdVisible = true;
    emit osdChanged();
    m_osdTimer.start();
}

} // namespace krane
