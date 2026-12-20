#pragma once

#include <QNetworkAccessManager>
#include <QObject>
#include <QPointer>
#include <QString>
#include <QUrl>

class QFile;
class QNetworkReply;

namespace krane {

struct RemoteUpdateInfo {
    bool valid = false;
    bool isRelease = false;
    QString version;       // Release tag (e.g. v0.2.1) or "main"
    QString commitSha;     // Commit SHA (full or 7+ chars)
    QString summary;       // Release title or first line of commit message
    QString changelog;     // Sanitized release notes or commit summary
    QString downloadUrl;   // Official GitHub tarball URL (verified)
    QString htmlUrl;       // Official GitHub page URL
    QString publishedAt;   // ISO timestamp
};

// Secure, async GitHub API client strictly pinned to behkerami-sudo/Krane.
// Checks the latest commit on the main branch directly (no stale release shadowing or caching)
// and downloads the exact commit tarball from codeload.github.com.
class GitHubClient : public QObject {
    Q_OBJECT

public:
    static constexpr const char *kRepoOwner = "behkerami-sudo";
    static constexpr const char *kRepoName = "Krane";
    static constexpr const char *kRepoHtmlUrl = "https://github.com/behkerami-sudo/Krane";
    static constexpr const char *kApiBase = "https://api.github.com/repos/behkerami-sudo/Krane";
    static constexpr const char *kCodeloadBase = "https://codeload.github.com/behkerami-sudo/Krane";

    explicit GitHubClient(QObject *parent = nullptr);
    ~GitHubClient() override;

    void checkLatestUpdate();
    void downloadTarball(const QString &url, const QString &destFilePath);
    void cancel();
    bool isBusy() const;

signals:
    void checkFinished(const krane::RemoteUpdateInfo &info);
    void checkFailed(const QString &errorMessage);
    void downloadProgress(qint64 bytesReceived, qint64 bytesTotal);
    void downloadFinished(const QString &savedPath, const QString &sha256Hex, qint64 totalBytes);
    void downloadFailed(const QString &errorMessage, bool cancelled);

private:
    void fetchMainCommit();
    void startDownloadHop(const QUrl &url, const QString &destFilePath, int redirectDepth);
    QNetworkRequest makeApiRequest(const QUrl &url) const;
    static QString describeHttpError(QNetworkReply *reply);
    void cleanupDownloadFile(bool removeFile);
    void abortReply(QPointer<QNetworkReply> &reply);

    QNetworkAccessManager m_nam;
    QPointer<QNetworkReply> m_checkReply;
    QPointer<QNetworkReply> m_downloadReply;
    QFile *m_downloadFile = nullptr;
    QString m_downloadPath;
    bool m_downloadCancelled = false;
};

} // namespace krane
