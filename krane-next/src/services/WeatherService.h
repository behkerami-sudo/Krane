#pragma once

#include <QNetworkAccessManager>
#include <QObject>
#include <QPointer>
#include <QString>
#include <QTimer>
#include <QVariantList>

class QNetworkReply;

namespace krane {

class WeatherService : public QObject {
    Q_OBJECT

    Q_PROPERTY(bool active READ active WRITE setActive NOTIFY activeChanged)
    Q_PROPERTY(bool hasLocation READ hasLocation NOTIFY locationChanged)
    Q_PROPERTY(bool hasData READ hasData NOTIFY dataChanged)
    Q_PROPERTY(bool loading READ loading NOTIFY loadingChanged)
    Q_PROPERTY(bool searching READ searching NOTIFY searchingChanged)
    Q_PROPERTY(bool isStale READ isStale NOTIFY dataChanged)
    Q_PROPERTY(QString lastError READ lastError NOTIFY errorChanged)
    Q_PROPERTY(QString searchError READ searchError NOTIFY searchErrorChanged)

    Q_PROPERTY(QString city READ city NOTIFY locationChanged)
    Q_PROPERTY(QString country READ country NOTIFY locationChanged)
    Q_PROPERTY(double latitude READ latitude NOTIFY locationChanged)
    Q_PROPERTY(double longitude READ longitude NOTIFY locationChanged)
    Q_PROPERTY(QString unit READ unit NOTIFY unitChanged)

    Q_PROPERTY(double temperatureC READ temperatureC NOTIFY dataChanged)
    Q_PROPERTY(double feelsLikeC READ feelsLikeC NOTIFY dataChanged)
    Q_PROPERTY(double highC READ highC NOTIFY dataChanged)
    Q_PROPERTY(double lowC READ lowC NOTIFY dataChanged)
    Q_PROPERTY(int displayTemperature READ displayTemperature NOTIFY dataChanged)
    Q_PROPERTY(int displayFeelsLike READ displayFeelsLike NOTIFY dataChanged)
    Q_PROPERTY(int displayHigh READ displayHigh NOTIFY dataChanged)
    Q_PROPERTY(int displayLow READ displayLow NOTIFY dataChanged)
    Q_PROPERTY(int humidity READ humidity NOTIFY dataChanged)
    Q_PROPERTY(double windKmh READ windKmh NOTIFY dataChanged)
    Q_PROPERTY(int weatherCode READ weatherCode NOTIFY dataChanged)
    Q_PROPERTY(bool isDay READ isDay NOTIFY dataChanged)
    Q_PROPERTY(QString conditionCategory READ conditionCategory NOTIFY dataChanged)
    Q_PROPERTY(QString conditionLabel READ conditionLabel NOTIFY dataChanged)
    Q_PROPERTY(QString lastUpdatedText READ lastUpdatedText NOTIFY dataChanged)
    Q_PROPERTY(QVariantList searchResults READ searchResults NOTIFY searchResultsChanged)

public:
    explicit WeatherService(QObject *parent = nullptr);
    ~WeatherService() override;

    bool active() const { return m_active; }
    void setActive(bool active);

    bool hasLocation() const { return !m_city.isEmpty(); }
    bool hasData() const { return m_hasData; }
    bool loading() const { return m_loading; }
    bool searching() const { return m_searching; }
    bool isStale() const { return m_isStale; }
    QString lastError() const { return m_lastError; }
    QString searchError() const { return m_searchError; }

    QString city() const { return m_city; }
    QString country() const { return m_country; }
    double latitude() const { return m_latitude; }
    double longitude() const { return m_longitude; }
    QString unit() const { return m_unit; }

    double temperatureC() const { return m_temperatureC; }
    double feelsLikeC() const { return m_feelsLikeC; }
    double highC() const { return m_highC; }
    double lowC() const { return m_lowC; }
    int displayTemperature() const;
    int displayFeelsLike() const;
    int displayHigh() const;
    int displayLow() const;
    int humidity() const { return m_humidity; }
    double windKmh() const { return m_windKmh; }
    int weatherCode() const { return m_weatherCode; }
    bool isDay() const { return m_isDay; }
    QString conditionCategory() const;
    QString conditionLabel() const;
    QString lastUpdatedText() const;
    QVariantList searchResults() const { return m_searchResults; }

    void configure(const QString &city, const QString &country,
                   double latitude, double longitude,
                   const QString &unit, int refreshMinutes);

    Q_INVOKABLE void refresh(bool force = false);
    Q_INVOKABLE void searchCities(const QString &query);
    Q_INVOKABLE void clearSearchResults();

signals:
    void activeChanged();
    void locationChanged();
    void unitChanged();
    void dataChanged();
    void loadingChanged();
    void searchingChanged();
    void errorChanged();
    void searchErrorChanged();
    void searchResultsChanged();

private:
    QString cacheFilePath() const;
    void loadCache();
    void saveCache() const;
    void updateTimer();
    void setLoading(bool loading);
    void setSearching(bool searching);
    void setError(const QString &msg);
    void setSearchError(const QString &msg);
    void abortReply(QPointer<QNetworkReply> &reply);

    QNetworkAccessManager m_nam;
    QPointer<QNetworkReply> m_forecastReply;
    QPointer<QNetworkReply> m_searchReply;
    QTimer m_refreshTimer;

    bool m_active = true;
    bool m_hasData = false;
    bool m_loading = false;
    bool m_searching = false;
    bool m_isStale = false;
    QString m_lastError;
    QString m_searchError;

    QString m_city;
    QString m_country;
    double m_latitude = 0.0;
    double m_longitude = 0.0;
    QString m_unit = QStringLiteral("C");
    int m_refreshMinutes = 30;

    double m_temperatureC = 0.0;
    double m_feelsLikeC = 0.0;
    double m_highC = 0.0;
    double m_lowC = 0.0;
    int m_humidity = 0;
    double m_windKmh = 0.0;
    int m_weatherCode = 3;
    bool m_isDay = true;
    qint64 m_lastFetchedMs = 0;

    QVariantList m_searchResults;
};

} // namespace krane
