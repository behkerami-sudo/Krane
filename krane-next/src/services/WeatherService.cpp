#include "WeatherService.h"
#include "core/CoreUtils.h"

#include <QDateTime>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QNetworkReply>
#include <QNetworkRequest>
#include <QSaveFile>
#include <QStandardPaths>
#include <QUrl>
#include <QUrlQuery>
#include <QVariantMap>
#include <cmath>

namespace krane {

namespace {
constexpr int kRequestTimeoutMs = 12000;
}

WeatherService::WeatherService(QObject *parent)
    : QObject(parent)
{
    m_refreshTimer.setSingleShot(false);
    connect(&m_refreshTimer, &QTimer::timeout, this, [this]() {
        refresh(false);
    });
}

WeatherService::~WeatherService()
{
    m_refreshTimer.stop();
    abortReply(m_forecastReply);
    abortReply(m_searchReply);
}

void WeatherService::abortReply(QPointer<QNetworkReply> &reply)
{
    if (reply) {
        reply->disconnect(this);
        reply->abort();
        reply->deleteLater();
        reply.clear();
    }
}

void WeatherService::setActive(bool active)
{
    if (m_active == active) return;
    m_active = active;
    emit activeChanged();
    updateTimer();
    if (m_active && hasLocation()) {
        refresh(false);
    }
}

void WeatherService::configure(const QString &city, const QString &country,
                               double latitude, double longitude,
                               const QString &unit, int refreshMinutes)
{
    const QString safeUnit = utils::isValidWeatherUnit(unit.toStdString()) ? unit : QStringLiteral("C");
    const int safeInterval = utils::clampWeatherRefreshMinutes(refreshMinutes);
    const double safeLat = utils::isValidLatitude(latitude) ? latitude : 0.0;
    const double safeLon = utils::isValidLongitude(longitude) ? longitude : 0.0;

    const bool locChanged = (m_city != city.trimmed()) ||
                            (m_country != country.trimmed()) ||
                            (std::abs(m_latitude - safeLat) > 0.001) ||
                            (std::abs(m_longitude - safeLon) > 0.001);
    const bool unitDidChange = (m_unit != safeUnit);

    m_city = city.trimmed();
    m_country = country.trimmed();
    m_latitude = safeLat;
    m_longitude = safeLon;
    m_unit = safeUnit;
    m_refreshMinutes = safeInterval;

    if (unitDidChange) {
        emit unitChanged();
        emit dataChanged();
    }

    if (locChanged) {
        abortReply(m_forecastReply);
        setLoading(false);
        setError(QString());
        m_hasData = false;
        m_isStale = false;
        m_lastFetchedMs = 0;

        if (hasLocation()) {
            loadCache();
        }
        emit locationChanged();
        emit dataChanged();
    }

    updateTimer();

    if (m_active && hasLocation()) {
        refresh(locChanged && !m_hasData);
    }
}

int WeatherService::displayTemperature() const
{
    return static_cast<int>(std::lround(utils::celsiusToDisplayTemp(m_temperatureC, m_unit.toStdString())));
}

int WeatherService::displayFeelsLike() const
{
    return static_cast<int>(std::lround(utils::celsiusToDisplayTemp(m_feelsLikeC, m_unit.toStdString())));
}

int WeatherService::displayHigh() const
{
    return static_cast<int>(std::lround(utils::celsiusToDisplayTemp(m_highC, m_unit.toStdString())));
}

int WeatherService::displayLow() const
{
    return static_cast<int>(std::lround(utils::celsiusToDisplayTemp(m_lowC, m_unit.toStdString())));
}

QString WeatherService::conditionCategory() const
{
    const auto cat = utils::wmoWeatherCategory(m_weatherCode);
    return QString::fromUtf8(cat.data(), static_cast<qsizetype>(cat.size()));
}

QString WeatherService::conditionLabel() const
{
    const auto lbl = utils::wmoWeatherLabel(m_weatherCode);
    return QString::fromUtf8(lbl.data(), static_cast<qsizetype>(lbl.size()));
}

QString WeatherService::lastUpdatedText() const
{
    if (!m_hasData || m_lastFetchedMs <= 0) {
        return QString();
    }
    const QDateTime dt = QDateTime::fromMSecsSinceEpoch(m_lastFetchedMs);
    return dt.toString(QStringLiteral("HH:mm"));
}

void WeatherService::setLoading(bool loading)
{
    if (m_loading == loading) return;
    m_loading = loading;
    emit loadingChanged();
}

void WeatherService::setSearching(bool searching)
{
    if (m_searching == searching) return;
    m_searching = searching;
    emit searchingChanged();
}

void WeatherService::setError(const QString &msg)
{
    if (m_lastError == msg) return;
    m_lastError = msg;
    emit errorChanged();
}

void WeatherService::setSearchError(const QString &msg)
{
    if (m_searchError == msg) return;
    m_searchError = msg;
    emit searchErrorChanged();
}

void WeatherService::updateTimer()
{
    if (m_active && hasLocation()) {
        m_refreshTimer.start(m_refreshMinutes * 60 * 1000);
    } else {
        m_refreshTimer.stop();
    }
}

QString WeatherService::cacheFilePath() const
{
    QString base = QStandardPaths::writableLocation(QStandardPaths::CacheLocation);
    if (base.isEmpty()) {
        base = QDir::homePath() + QStringLiteral("/.cache/krane-next");
    }
    return base + QStringLiteral("/weather-cache.json");
}

void WeatherService::loadCache()
{
    QFile file(cacheFilePath());
    if (!file.exists() || !file.open(QIODevice::ReadOnly)) {
        return;
    }

    QJsonParseError err{};
    const QJsonDocument doc = QJsonDocument::fromJson(file.readAll(), &err);
    if (err.error != QJsonParseError::NoError || !doc.isObject()) {
        return;
    }

    const QJsonObject obj = doc.object();
    const double cachedLat = obj.value(QStringLiteral("latitude")).toDouble(999.0);
    const double cachedLon = obj.value(QStringLiteral("longitude")).toDouble(999.0);
    if (std::abs(cachedLat - m_latitude) > 0.01 || std::abs(cachedLon - m_longitude) > 0.01) {
        return;
    }

    m_temperatureC = obj.value(QStringLiteral("temperatureC")).toDouble(0.0);
    m_feelsLikeC = obj.value(QStringLiteral("feelsLikeC")).toDouble(m_temperatureC);
    m_highC = obj.value(QStringLiteral("highC")).toDouble(m_temperatureC);
    m_lowC = obj.value(QStringLiteral("lowC")).toDouble(m_temperatureC);
    m_humidity = obj.value(QStringLiteral("humidity")).toInt(0);
    m_windKmh = obj.value(QStringLiteral("windKmh")).toDouble(0.0);
    m_weatherCode = obj.value(QStringLiteral("weatherCode")).toInt(3);
    m_isDay = obj.value(QStringLiteral("isDay")).toBool(true);
    m_lastFetchedMs = static_cast<qint64>(obj.value(QStringLiteral("lastFetchedMs")).toDouble(0));
    m_hasData = m_lastFetchedMs > 0;

    const qint64 ageMs = QDateTime::currentMSecsSinceEpoch() - m_lastFetchedMs;
    m_isStale = (ageMs > static_cast<qint64>(m_refreshMinutes) * 60 * 1000);
}

void WeatherService::saveCache() const
{
    if (!m_hasData || !hasLocation()) return;

    const QString path = cacheFilePath();
    if (!QDir().mkpath(QFileInfo(path).absolutePath())) {
        return;
    }

    QJsonObject obj;
    obj.insert(QStringLiteral("city"), m_city);
    obj.insert(QStringLiteral("country"), m_country);
    obj.insert(QStringLiteral("latitude"), m_latitude);
    obj.insert(QStringLiteral("longitude"), m_longitude);
    obj.insert(QStringLiteral("temperatureC"), m_temperatureC);
    obj.insert(QStringLiteral("feelsLikeC"), m_feelsLikeC);
    obj.insert(QStringLiteral("highC"), m_highC);
    obj.insert(QStringLiteral("lowC"), m_lowC);
    obj.insert(QStringLiteral("humidity"), m_humidity);
    obj.insert(QStringLiteral("windKmh"), m_windKmh);
    obj.insert(QStringLiteral("weatherCode"), m_weatherCode);
    obj.insert(QStringLiteral("isDay"), m_isDay);
    obj.insert(QStringLiteral("lastFetchedMs"), static_cast<double>(m_lastFetchedMs));

    QSaveFile file(path);
    if (!file.open(QIODevice::WriteOnly | QIODevice::Truncate)) {
        return;
    }
    file.write(QJsonDocument(obj).toJson(QJsonDocument::Compact));
    file.commit();
}

void WeatherService::refresh(bool force)
{
    if (!hasLocation()) {
        setError(QString());
        return;
    }

    if (!force && m_hasData && m_lastFetchedMs > 0) {
        const qint64 ageMs = QDateTime::currentMSecsSinceEpoch() - m_lastFetchedMs;
        const qint64 minAgeMs = static_cast<qint64>(m_refreshMinutes) * 60 * 1000;
        if (ageMs >= 0 && ageMs < minAgeMs) {
            return;
        }
    }

    abortReply(m_forecastReply);
    setLoading(true);
    setError(QString());

    QUrl url(QStringLiteral("https://api.open-meteo.com/v1/forecast"));
    QUrlQuery query;
    query.addQueryItem(QStringLiteral("latitude"), QString::number(m_latitude, 'f', 4));
    query.addQueryItem(QStringLiteral("longitude"), QString::number(m_longitude, 'f', 4));
    query.addQueryItem(QStringLiteral("current"),
                       QStringLiteral("temperature_2m,apparent_temperature,relative_humidity_2m,weather_code,is_day,wind_speed_10m"));
    query.addQueryItem(QStringLiteral("daily"), QStringLiteral("temperature_2m_max,temperature_2m_min"));
    query.addQueryItem(QStringLiteral("timezone"), QStringLiteral("auto"));
    query.addQueryItem(QStringLiteral("forecast_days"), QStringLiteral("1"));
    url.setQuery(query);

    QNetworkRequest req(url);
    req.setTransferTimeout(kRequestTimeoutMs);
    req.setHeader(QNetworkRequest::UserAgentHeader, QStringLiteral("KraneNext/0.2.0 (Arch Linux ARM)"));

    QNetworkReply *reply = m_nam.get(req);
    m_forecastReply = reply;

    connect(reply, &QNetworkReply::finished, this, [this, reply]() {
        if (m_forecastReply == reply) {
            m_forecastReply.clear();
        }
        setLoading(false);

        if (reply->error() != QNetworkReply::NoError) {
            const QString errMsg = (reply->error() == QNetworkReply::HostNotFoundError ||
                                    reply->error() == QNetworkReply::NetworkSessionFailedError ||
                                    reply->error() == QNetworkReply::TemporaryNetworkFailureError)
                ? QStringLiteral("Offline — unable to reach Open-Meteo")
                : QStringLiteral("Weather update failed: %1").arg(reply->errorString());
            setError(errMsg);
            if (m_hasData) {
                m_isStale = true;
                emit dataChanged();
            }
            reply->deleteLater();
            return;
        }

        const QByteArray payload = reply->readAll();
        reply->deleteLater();

        QJsonParseError parseErr{};
        const QJsonDocument doc = QJsonDocument::fromJson(payload, &parseErr);
        if (parseErr.error != QJsonParseError::NoError || !doc.isObject()) {
            setError(QStringLiteral("Invalid weather response"));
            if (m_hasData) {
                m_isStale = true;
                emit dataChanged();
            }
            return;
        }

        const QJsonObject root = doc.object();
        const QJsonObject current = root.value(QStringLiteral("current")).toObject();
        if (current.isEmpty()) {
            setError(QStringLiteral("Weather response missing current conditions"));
            return;
        }

        m_temperatureC = current.value(QStringLiteral("temperature_2m")).toDouble(0.0);
        m_feelsLikeC = current.value(QStringLiteral("apparent_temperature")).toDouble(m_temperatureC);
        m_humidity = qBound(0, current.value(QStringLiteral("relative_humidity_2m")).toInt(0), 100);
        m_weatherCode = current.value(QStringLiteral("weather_code")).toInt(3);
        m_isDay = current.value(QStringLiteral("is_day")).toInt(1) != 0;
        m_windKmh = qMax(0.0, current.value(QStringLiteral("wind_speed_10m")).toDouble(0.0));

        const QJsonObject daily = root.value(QStringLiteral("daily")).toObject();
        const QJsonArray maxArr = daily.value(QStringLiteral("temperature_2m_max")).toArray();
        const QJsonArray minArr = daily.value(QStringLiteral("temperature_2m_min")).toArray();
        m_highC = !maxArr.isEmpty() ? maxArr.first().toDouble(m_temperatureC) : m_temperatureC;
        m_lowC = !minArr.isEmpty() ? minArr.first().toDouble(m_temperatureC) : m_temperatureC;

        m_lastFetchedMs = QDateTime::currentMSecsSinceEpoch();
        m_hasData = true;
        m_isStale = false;
        setError(QString());
        saveCache();
        emit dataChanged();
    });
}

void WeatherService::searchCities(const QString &query)
{
    const QString trimmed = query.trimmed();
    if (trimmed.size() < 2) {
        abortReply(m_searchReply);
        setSearching(false);
        setSearchError(QStringLiteral("Enter at least 2 characters to search."));
        m_searchResults.clear();
        emit searchResultsChanged();
        return;
    }

    abortReply(m_searchReply);
    setSearching(true);
    setSearchError(QString());

    QUrl url(QStringLiteral("https://geocoding-api.open-meteo.com/v1/search"));
    QUrlQuery q;
    q.addQueryItem(QStringLiteral("name"), trimmed);
    q.addQueryItem(QStringLiteral("count"), QStringLiteral("6"));
    q.addQueryItem(QStringLiteral("language"), QStringLiteral("en"));
    q.addQueryItem(QStringLiteral("format"), QStringLiteral("json"));
    url.setQuery(q);

    QNetworkRequest req(url);
    req.setTransferTimeout(kRequestTimeoutMs);
    req.setHeader(QNetworkRequest::UserAgentHeader, QStringLiteral("KraneNext/0.2.0 (Arch Linux ARM)"));

    QNetworkReply *reply = m_nam.get(req);
    m_searchReply = reply;

    connect(reply, &QNetworkReply::finished, this, [this, reply]() {
        if (m_searchReply == reply) {
            m_searchReply.clear();
        }
        setSearching(false);

        if (reply->error() != QNetworkReply::NoError) {
            setSearchError(QStringLiteral("City search failed: %1").arg(reply->errorString()));
            reply->deleteLater();
            return;
        }

        const QByteArray payload = reply->readAll();
        reply->deleteLater();

        QJsonParseError parseErr{};
        const QJsonDocument doc = QJsonDocument::fromJson(payload, &parseErr);
        if (parseErr.error != QJsonParseError::NoError || !doc.isObject()) {
            setSearchError(QStringLiteral("Invalid geocoding response"));
            return;
        }

        QVariantList out;
        const QJsonArray results = doc.object().value(QStringLiteral("results")).toArray();
        for (const QJsonValue &val : results) {
            if (!val.isObject()) continue;
            const QJsonObject item = val.toObject();
            const QString name = item.value(QStringLiteral("name")).toString().trimmed();
            if (name.isEmpty()) continue;

            const QString admin1 = item.value(QStringLiteral("admin1")).toString().trimmed();
            const QString country = item.value(QStringLiteral("country")).toString().trimmed();
            const double lat = item.value(QStringLiteral("latitude")).toDouble();
            const double lon = item.value(QStringLiteral("longitude")).toDouble();
            if (!utils::isValidLatitude(lat) || !utils::isValidLongitude(lon)) continue;

            QStringList parts = {name};
            if (!admin1.isEmpty() && admin1 != name) parts.append(admin1);
            if (!country.isEmpty()) parts.append(country);

            out.append(QVariantMap{
                {QStringLiteral("name"), name},
                {QStringLiteral("admin1"), admin1},
                {QStringLiteral("country"), country},
                {QStringLiteral("latitude"), lat},
                {QStringLiteral("longitude"), lon},
                {QStringLiteral("displayName"), parts.join(QStringLiteral(", "))},
            });
        }

        m_searchResults = out;
        if (out.isEmpty()) {
            setSearchError(QStringLiteral("No matching cities found."));
        }
        emit searchResultsChanged();
    });
}

void WeatherService::clearSearchResults()
{
    abortReply(m_searchReply);
    setSearching(false);
    setSearchError(QString());
    if (!m_searchResults.isEmpty()) {
        m_searchResults.clear();
        emit searchResultsChanged();
    }
}

} // namespace krane
