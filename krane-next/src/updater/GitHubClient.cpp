#include "GitHubClient.h"

#include "core/CoreUtils.h"

#include <QCryptographicHash>
#include <QFile>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QNetworkReply>
#include <QNetworkRequest>

namespace krane {

namespace {

constexpr int kApiTimeoutMs = 20000;
constexpr int kDownloadTimeoutMs = 120000;
constexpr int kMaxRedirects = 4;
constexpr qint64 kMaxArchiveBytes = 250LL * 1024LL * 1024LL; // 250 MB safety cap

QString sanitizePlainNotes(const QString &raw)
{
    const std::string stripped = utils::sanitizeNotificationMarkup(raw.toStdString());
    QString out = QString::fromStdString(stripped).trimmed();
    if (out.size() > 8000) {
        out = out.left(8000) + QStringLiteral("\n…");
    }
    return out;
}

} // namespace

GitHubClient::GitHubClient(QObject *parent)
    : QObject(parent)
{
}

GitHubClient::~GitHubClient()
{
    cancel();
}

bool GitHubClient::isBusy() const
{
    return !m_checkReply.isNull() || !m_downloadReply.isNull();
}

void GitHubClient::abortReply(QPointer<QNetworkReply> &reply)
{
    if (!reply.isNull()) {
        reply->disconnect(this);
        reply->abort();
        reply->deleteLater();
        reply = nullptr;
    }
}

void GitHubClient::cleanupDownloadFile(bool removeFile)
{
    if (m_downloadFile) {
        m_downloadFile->flush();
        m_downloadFile->close();
        delete m_downloadFile;
        m_downloadFile = nullptr;
    }
    if (removeFile && !m_downloadPath.isEmpty()) {
        QFile::remove(m_downloadPath);
    }
}

void GitHubClient::cancel()
{
    abortReply(m_checkReply);
    if (!m_downloadReply.isNull()) {
        m_downloadCancelled = true;
        abortReply(m_downloadReply);
        cleanupDownloadFile(true);
        emit downloadFailed(QStringLiteral("Download cancelled by user."), true);
    } else {
        cleanupDownloadFile(false);
    }
}

QNetworkRequest GitHubClient::makeApiRequest(const QUrl &url) const
{
    QNetworkRequest req(url);
    req.setRawHeader("User-Agent", "KraneNext-Updater/0.2.0");
    req.setRawHeader("Accept", "application/vnd.github+json");
    req.setRawHeader("X-GitHub-Api-Version", "2022-11-28");
    req.setTransferTimeout(kApiTimeoutMs);
    return req;
}

QString GitHubClient::describeHttpError(QNetworkReply *reply)
{
    if (!reply) return QStringLiteral("Unknown network error.");
    const int status = reply->attribute(QNetworkRequest::HttpStatusCodeAttribute).toInt();
    if (status == 403 || status == 429) {
        const QByteArray rem = reply->rawHeader("X-RateLimit-Remaining");
        if (rem == "0" || status == 429) {
            return QStringLiteral("GitHub API rate limit reached. Please try again later.");
        }
    }
    if (status == 404) {
        return QStringLiteral("Repository resource not found on GitHub (HTTP 404).");
    }
    if (status >= 500) {
        return QStringLiteral("GitHub server error (HTTP %1).").arg(status);
    }
    return reply->errorString();
}

void GitHubClient::checkLatestUpdate()
{
    abortReply(m_checkReply);

    const QString releaseUrlStr = QString::fromLatin1(kApiBase) + QStringLiteral("/releases/latest");
    if (!utils::isOfficialKraneRepoUrl(releaseUrlStr.toStdString())) {
        emit checkFailed(QStringLiteral("Invalid repository URL rejected."));
        return;
    }

    QNetworkReply *reply = m_nam.get(makeApiRequest(QUrl(releaseUrlStr)));
    m_checkReply = reply;

    connect(reply, &QNetworkReply::finished, this, [this, reply]() {
        if (m_checkReply != reply) {
            reply->deleteLater();
            return;
        }
        m_checkReply = nullptr;

        const int status = reply->attribute(QNetworkRequest::HttpStatusCodeAttribute).toInt();
        const QByteArray payload = reply->readAll();
        const auto netErr = reply->error();
        const QString errText = describeHttpError(reply);
        reply->deleteLater();

        // No stable release published yet: cleanly fall back to main branch head commit.
        if (status == 404) {
            fetchMainCommit();
            return;
        }

        if (netErr != QNetworkReply::NoError) {
            emit checkFailed(QStringLiteral("Could not check GitHub releases: %1").arg(errText));
            return;
        }

        QJsonParseError parseErr{};
        const QJsonDocument doc = QJsonDocument::fromJson(payload, &parseErr);
        if (parseErr.error != QJsonParseError::NoError || !doc.isObject()) {
            emit checkFailed(QStringLiteral("Malformed GitHub release response."));
            return;
        }

        const QJsonObject obj = doc.object();
        const bool isDraft = obj.value(QStringLiteral("draft")).toBool();
        const bool isPre = obj.value(QStringLiteral("prerelease")).toBool();
        const QString tag = obj.value(QStringLiteral("tag_name")).toString().trimmed();

        if (isDraft || isPre || !utils::isValidReleaseTag(tag.toStdString())) {
            fetchMainCommit();
            return;
        }

        QString tarballUrl = obj.value(QStringLiteral("tarball_url")).toString().trimmed();
        if (tarballUrl.isEmpty() || !utils::isOfficialKraneRepoUrl(tarballUrl.toStdString())) {
            tarballUrl = QString::fromLatin1(kApiBase) + QStringLiteral("/tarball/") + tag;
        }

        RemoteUpdateInfo info;
        info.valid = true;
        info.isRelease = true;
        info.version = tag;
        info.commitSha = obj.value(QStringLiteral("target_commitish")).toString().trimmed();
        info.summary = obj.value(QStringLiteral("name")).toString().trimmed();
        if (info.summary.isEmpty()) info.summary = QStringLiteral("Release %1").arg(tag);
        info.changelog = sanitizePlainNotes(obj.value(QStringLiteral("body")).toString());
        if (info.changelog.isEmpty()) {
            info.changelog = QStringLiteral("Stable release %1 published on GitHub.").arg(tag);
        }
        info.downloadUrl = tarballUrl;
        info.htmlUrl = obj.value(QStringLiteral("html_url")).toString().trimmed();
        if (!utils::isOfficialKraneRepoUrl(info.htmlUrl.toStdString())) {
            info.htmlUrl = QString::fromLatin1(kRepoHtmlUrl);
        }
        info.publishedAt = obj.value(QStringLiteral("published_at")).toString().trimmed();

        emit checkFinished(info);
    });
}

void GitHubClient::fetchMainCommit()
{
    const QString commitUrlStr = QString::fromLatin1(kApiBase) + QStringLiteral("/commits/main");
    if (!utils::isOfficialKraneRepoUrl(commitUrlStr.toStdString())) {
        emit checkFailed(QStringLiteral("Invalid commit endpoint rejected."));
        return;
    }

    QNetworkReply *reply = m_nam.get(makeApiRequest(QUrl(commitUrlStr)));
    m_checkReply = reply;

    connect(reply, &QNetworkReply::finished, this, [this, reply]() {
        if (m_checkReply != reply) {
            reply->deleteLater();
            return;
        }
        m_checkReply = nullptr;

        const QByteArray payload = reply->readAll();
        const auto netErr = reply->error();
        const QString errText = describeHttpError(reply);
        reply->deleteLater();

        if (netErr != QNetworkReply::NoError) {
            emit checkFailed(QStringLiteral("Could not check main branch: %1").arg(errText));
            return;
        }

        QJsonParseError parseErr{};
        const QJsonDocument doc = QJsonDocument::fromJson(payload, &parseErr);
        if (parseErr.error != QJsonParseError::NoError || !doc.isObject()) {
            emit checkFailed(QStringLiteral("Malformed GitHub commit response."));
            return;
        }

        const QJsonObject obj = doc.object();
        const QString sha = obj.value(QStringLiteral("sha")).toString().trimmed();
        if (!utils::isValidCommitSha(sha.toStdString())) {
            emit checkFailed(QStringLiteral("Invalid commit SHA returned from GitHub."));
            return;
        }

        const QJsonObject commitObj = obj.value(QStringLiteral("commit")).toObject();
        const QString message = commitObj.value(QStringLiteral("message")).toString().trimmed();
        const QString dateStr = commitObj.value(QStringLiteral("committer")).toObject().value(QStringLiteral("date")).toString().trimmed();
        const QString firstLine = message.section(QLatin1Char('\n'), 0, 0).trimmed();

        RemoteUpdateInfo info;
        info.valid = true;
        info.isRelease = false;
        info.version = QStringLiteral("main@%1").arg(sha.left(7));
        info.commitSha = sha;
        info.summary = firstLine.isEmpty() ? QStringLiteral("Latest commit on main") : firstLine;
        info.changelog = sanitizePlainNotes(message.isEmpty() ? info.summary : message);
        info.downloadUrl = QString::fromLatin1(kApiBase) + QStringLiteral("/tarball/") + sha;
        info.htmlUrl = obj.value(QStringLiteral("html_url")).toString().trimmed();
        if (!utils::isOfficialKraneRepoUrl(info.htmlUrl.toStdString())) {
            info.htmlUrl = QString::fromLatin1(kRepoHtmlUrl);
        }
        info.publishedAt = dateStr;

        emit checkFinished(info);
    });
}

void GitHubClient::downloadTarball(const QString &url, const QString &destFilePath)
{
    abortReply(m_downloadReply);
    cleanupDownloadFile(true);
    m_downloadCancelled = false;

    if (!utils::isOfficialKraneRepoUrl(url.toStdString())) {
        emit downloadFailed(QStringLiteral("Blocked untrusted download URL."), false);
        return;
    }

    m_downloadPath = destFilePath;
    m_downloadFile = new QFile(destFilePath, this);
    if (!m_downloadFile->open(QIODevice::WriteOnly | QIODevice::Truncate)) {
        cleanupDownloadFile(false);
        emit downloadFailed(QStringLiteral("Could not create temporary download file."), false);
        return;
    }

    startDownloadHop(QUrl(url), destFilePath, 0);
}

void GitHubClient::startDownloadHop(const QUrl &url, const QString &destFilePath, int redirectDepth)
{
    if (redirectDepth > kMaxRedirects) {
        cleanupDownloadFile(true);
        emit downloadFailed(QStringLiteral("Too many redirects while downloading update."), false);
        return;
    }

    if (!utils::isOfficialKraneRepoUrl(url.toString().toStdString())) {
        cleanupDownloadFile(true);
        emit downloadFailed(QStringLiteral("Blocked redirect to untrusted domain: %1").arg(url.host()), false);
        return;
    }

    QNetworkRequest req(url);
    req.setRawHeader("User-Agent", "KraneNext-Updater/0.2.0");
    req.setRawHeader("Accept", "application/vnd.github+json");
    req.setTransferTimeout(kDownloadTimeoutMs);
    // Validate redirects manually against our official GitHub allowlist
    req.setAttribute(QNetworkRequest::RedirectPolicyAttribute, QNetworkRequest::ManualRedirectPolicy);

    QNetworkReply *reply = m_nam.get(req);
    m_downloadReply = reply;

    connect(reply, &QNetworkReply::readyRead, this, [this, reply]() {
        if (m_downloadReply != reply || !m_downloadFile) return;
        const QByteArray chunk = reply->readAll();
        if (chunk.isEmpty()) return;
        if (m_downloadFile->size() + chunk.size() > kMaxArchiveBytes) {
            abortReply(m_downloadReply);
            cleanupDownloadFile(true);
            emit downloadFailed(QStringLiteral("Download exceeded maximum safe archive size (250 MB)."), false);
            return;
        }
        m_downloadFile->write(chunk);
    });

    connect(reply, &QNetworkReply::downloadProgress, this, [this, reply](qint64 recvd, qint64 total) {
        if (m_downloadReply != reply) return;
        if (recvd > 0) {
            emit downloadProgress(recvd, total);
        }
    });

    connect(reply, &QNetworkReply::finished, this, [this, reply, destFilePath, redirectDepth]() {
        if (m_downloadReply != reply) {
            reply->deleteLater();
            return;
        }
        m_downloadReply = nullptr;

        if (m_downloadCancelled) {
            reply->deleteLater();
            return;
        }

        const QVariant redirectTarget = reply->attribute(QNetworkRequest::RedirectionTargetAttribute);
        if (redirectTarget.isValid()) {
            const QUrl nextUrl = reply->url().resolved(redirectTarget.toUrl());
            reply->deleteLater();
            if (m_downloadFile) {
                m_downloadFile->resize(0);
            }
            startDownloadHop(nextUrl, destFilePath, redirectDepth + 1);
            return;
        }

        if (reply->error() != QNetworkReply::NoError) {
            const QString errText = describeHttpError(reply);
            reply->deleteLater();
            cleanupDownloadFile(true);
            emit downloadFailed(QStringLiteral("Download failed: %1").arg(errText), false);
            return;
        }

        if (m_downloadFile) {
            const QByteArray tail = reply->readAll();
            if (!tail.isEmpty()) {
                m_downloadFile->write(tail);
            }
        }
        reply->deleteLater();
        cleanupDownloadFile(false);

        QFile verifyFile(destFilePath);
        if (!verifyFile.open(QIODevice::ReadOnly) || verifyFile.size() < 1024) {
            verifyFile.close();
            QFile::remove(destFilePath);
            emit downloadFailed(QStringLiteral("Downloaded archive is empty or corrupted."), false);
            return;
        }

        QCryptographicHash hasher(QCryptographicHash::Sha256);
        if (!hasher.addData(&verifyFile)) {
            verifyFile.close();
            QFile::remove(destFilePath);
            emit downloadFailed(QStringLiteral("Failed to compute archive checksum."), false);
            return;
        }
        const qint64 totalBytes = verifyFile.size();
        verifyFile.close();

        emit downloadFinished(destFilePath, QString::fromLatin1(hasher.result().toHex()), totalBytes);
    });
}

} // namespace krane
