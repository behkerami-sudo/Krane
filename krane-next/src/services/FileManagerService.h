#pragma once

#include <QObject>
#include <QString>
#include <QStringList>
#include <QVariantList>

namespace krane {

// Lightweight native file manager backend using only Qt6::Core + Qt6::Gui.
// Designed for MediaTek MT8183 (~4 GB RAM) with PCManFM-Qt fallback for advanced operations.
class FileManagerService : public QObject {
    Q_OBJECT

    Q_PROPERTY(QString currentPath READ currentPath NOTIFY currentPathChanged)
    Q_PROPERTY(QVariantList entries READ entries NOTIFY entriesChanged)
    Q_PROPERTY(QVariantList places READ places NOTIFY placesChanged)
    Q_PROPERTY(QVariantList breadcrumbs READ breadcrumbs NOTIFY currentPathChanged)
    Q_PROPERTY(bool canGoBack READ canGoBack NOTIFY historyChanged)
    Q_PROPERTY(bool canGoForward READ canGoForward NOTIFY historyChanged)
    Q_PROPERTY(bool canGoUp READ canGoUp NOTIFY currentPathChanged)
    Q_PROPERTY(bool showHidden READ showHidden WRITE setShowHidden NOTIFY showHiddenChanged)
    Q_PROPERTY(QString viewMode READ viewMode WRITE setViewMode NOTIFY viewModeChanged)
    Q_PROPERTY(QString filterText READ filterText WRITE setFilterText NOTIFY filterTextChanged)
    Q_PROPERTY(QString clipboardPath READ clipboardPath NOTIFY clipboardChanged)
    Q_PROPERTY(bool clipboardIsCut READ clipboardIsCut NOTIFY clipboardChanged)
    Q_PROPERTY(QString lastError READ lastError NOTIFY statusChanged)
    Q_PROPERTY(QString statusText READ statusText NOTIFY statusChanged)
    Q_PROPERTY(int entryCount READ entryCount NOTIFY entriesChanged)

public:
    explicit FileManagerService(QObject *parent = nullptr);

    QString currentPath() const { return m_currentPath; }
    QVariantList entries() const { return m_entries; }
    QVariantList places() const { return m_places; }
    QVariantList breadcrumbs() const { return m_breadcrumbs; }
    bool canGoBack() const { return m_historyIndex > 0; }
    bool canGoForward() const { return m_historyIndex >= 0 && m_historyIndex + 1 < m_history.size(); }
    bool canGoUp() const;
    bool showHidden() const { return m_showHidden; }
    void setShowHidden(bool show);
    QString viewMode() const { return m_viewMode; }
    void setViewMode(const QString &mode);
    QString filterText() const { return m_filterText; }
    void setFilterText(const QString &text);
    QString clipboardPath() const { return m_clipboardPath; }
    bool clipboardIsCut() const { return m_clipboardIsCut; }
    QString lastError() const { return m_lastError; }
    QString statusText() const { return m_statusText; }
    int entryCount() const { return m_entries.size(); }

    Q_INVOKABLE void navigateTo(const QString &path);
    Q_INVOKABLE void goBack();
    Q_INVOKABLE void goForward();
    Q_INVOKABLE void goUp();
    Q_INVOKABLE void refresh();
    Q_INVOKABLE void openEntry(const QString &path);
    Q_INVOKABLE bool createFolder(const QString &name);
    Q_INVOKABLE bool renameEntry(const QString &path, const QString &newName);
    Q_INVOKABLE bool deleteEntry(const QString &path);
    Q_INVOKABLE void copyEntry(const QString &path);
    Q_INVOKABLE void cutEntry(const QString &path);
    Q_INVOKABLE bool pasteHere();
    Q_INVOKABLE void openInPcmanfm(const QString &path = QString());
    Q_INVOKABLE void clearError();

signals:
    void currentPathChanged();
    void entriesChanged();
    void placesChanged();
    void historyChanged();
    void showHiddenChanged();
    void viewModeChanged();
    void filterTextChanged();
    void clipboardChanged();
    void statusChanged();

private:
    void setCurrentPathInternal(const QString &path, bool recordHistory);
    void rebuildPlaces();
    void rebuildBreadcrumbs();
    void reloadDirectory();
    void setError(const QString &message);
    void setStatus(const QString &message);
    static QString formatSize(qint64 bytes);
    static QString iconForFile(bool isDir, const QString &suffix);
    static bool isImageSuffix(const QString &suffix);
    static bool copyDirectoryRecursive(const QString &srcPath, const QString &dstPath);
    static bool isValidEntryName(const QString &name);

    QString m_currentPath;
    QStringList m_history;
    int m_historyIndex = -1;
    QVariantList m_entries;
    QVariantList m_places;
    QVariantList m_breadcrumbs;
    bool m_showHidden = false;
    QString m_viewMode = QStringLiteral("grid");
    QString m_filterText;
    QString m_clipboardPath;
    bool m_clipboardIsCut = false;
    QString m_lastError;
    QString m_statusText;
};

} // namespace krane
