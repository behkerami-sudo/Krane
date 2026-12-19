#pragma once

#include <QObject>
#include <QString>
#include <QStringList>
#include <QVariantList>
#include <QHash>

namespace krane {

class AppIndexService : public QObject {
    Q_OBJECT

    Q_PROPERTY(QVariantList allApps READ allApps NOTIFY appsChanged)
    Q_PROPERTY(QStringList categories READ categories NOTIFY appsChanged)

public:
    explicit AppIndexService(QObject *parent = nullptr);

    QVariantList allApps() const { return m_apps; }
    QStringList categories() const { return m_categories; }

    Q_INVOKABLE void rescan();
    Q_INVOKABLE QVariantList filterApps(const QString &query, const QString &category = QString()) const;
    Q_INVOKABLE QVariantList pinnedAppEntries(const QStringList &pinnedIds) const;
    Q_INVOKABLE QVariantList commandPaletteResults(const QString &query) const;
    Q_INVOKABLE bool launchApp(const QString &desktopId);
    Q_INVOKABLE bool launchCommand(const QString &command);
    Q_INVOKABLE QString evaluateMath(const QString &expression) const;

signals:
    void appsChanged();
    void systemActionRequested(const QString &action);

private:
    struct AppRecord {
        QString desktopId;
        QString name;
        QString genericName;
        QString comment;
        QString exec;
        QString icon;
        QString category;
        QString workingDir;
        bool terminal = false;
        int launchCount = 0;
    };

    static QString stripFieldCodes(const QString &execLine);
    static QString normalizeCategory(const QString &rawCategories);
    static QVariantMap toVariantMap(const AppRecord &rec);
    static int matchScore(const AppRecord &rec, const QString &queryLower);

    QList<AppRecord> m_records;
    QHash<QString, int> m_indexById;
    QVariantList m_apps;
    QStringList m_categories;
};

} // namespace krane
