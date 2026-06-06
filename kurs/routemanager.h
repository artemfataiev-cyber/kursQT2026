#ifndef ROUTEMANAGER_H
#define ROUTEMANAGER_H

#include <QObject>
#include <QString>
#include <QFile>
#include <QTextStream>
#include <QDateTime>
#include <QNetworkAccessManager>
#include <QNetworkReply>
#include <QNetworkRequest>
#include <QJsonDocument>
#include <QJsonObject>
#include <QJsonArray>
#include <QUrlQuery>
#include <QVariantList>
#include <QGeoCoordinate>

class RouteManager : public QObject
{
    Q_OBJECT
    Q_PROPERTY(QString lastSavedRoute READ lastSavedRoute NOTIFY lastSavedRouteChanged)

public:
    explicit RouteManager(QObject *parent = nullptr);

    Q_INVOKABLE void searchLocation(const QString &text, bool isPointA);
    Q_INVOKABLE void getAddressFromCoords(double lat, double lon, bool isPointA);
    Q_INVOKABLE void fetchRoute(double latA, double lonA, double latB, double lonB);

    QString lastSavedRoute() const;

signals:
    void locationFound(double lat, double lon, const QString &fullAddress, const QString &shortAddress, bool isPointA, const QString &displayName);
    void addressFromCoordsFound(const QString &fullAddress, const QString &shortAddress, bool isPointA);
    void routeFetched(const QVariantList &pathPoints, const QString &distance);
    void lastSavedRouteChanged();

private:
    QString m_lastSavedRoute;
    QNetworkAccessManager *m_networkManager;
    const QString m_userAgent = "NureFataevKIYKIy-25-1";

    QString m_tempShortA = "Точка А";
    QString m_tempShortB = "Точка Б";

    void saveRouteToHistory(const QString &pointA, const QString &pointB, const QString &distance);
    void loadRouteFromHistory();
};

#endif