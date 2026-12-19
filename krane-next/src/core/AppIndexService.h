#pragma once

#include <QFileSystemWatcher>
#include <QHash>
#include <QObject>
#include <QString>
#include <QStringList>
#include <QTimer>
#include <QVariantList>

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
    Q_INVOKABLE bool copyToClipboard(const QString &text) const;

signals:
    void appsChanged();
    void systemActionRequested(const QString &action);
    void launchFailed(const QString &message);

private:
    struct AppRecord {
        QString desktopId;
        QString name;
        QString genericName;
        QString comment;
        QString exec;
        QString tryExec;
        QString icon;
        QString category;
        QString workingDir;
        bool terminal = false;
        int launchCount = 0;
    };

    void setupWatcher(const QStringList &dirs);
    static bool passesDesktopVisibility(const QString &onlyShowIn, const QString &notShowIn);
    static bool passesTryExec(const QString &tryExec);
    static QString normalizeCategory(const QString &rawCategories);
    static QVariantMap toVariantMap(const AppRecord &rec);
    static int matchScore(const AppRecord &rec, const QString &queryLower);

    QList<AppRecord> m_records;
    QHash<QString, int> m_indexById;
    QHash<QString, int> m_launchCounts;
    QVariantList m_apps;
    QStringList m_categories;
    QFileSystemWatcher m_watcher;
    QTimer m_rescanTimer;
};

} // namespace krane
