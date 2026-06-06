#include "routemanager.h"
#include <QDebug>

RouteManager::RouteManager(QObject *parent) : QObject(parent)
{
    m_networkManager = new QNetworkAccessManager(this);
    m_lastSavedRoute = "Історія порожня";
    loadRouteFromHistory();
}

QString RouteManager::lastSavedRoute() const
{
    return m_lastSavedRoute;
}

//пошук назвою
void RouteManager::searchLocation(const QString &text, bool isPointA)
{
    if (text.length() < 3) return;

    QString urlStr = "https://nominatim.openstreetmap.org/search?format=json&addressdetails=1&limit=1&q=" + QUrl::toPercentEncoding(text);
    QNetworkRequest request((QUrl(urlStr)));
    request.setHeader(QNetworkRequest::UserAgentHeader, m_userAgent);

    QNetworkReply *reply = m_networkManager->get(request);
    connect(reply, &QNetworkReply::finished, this, [this, reply, isPointA]() {
        if (reply->error() == QNetworkReply::NoError) {
            QJsonDocument doc = QJsonDocument::fromJson(reply->readAll());
            QJsonArray arr = doc.array();
            if (!arr.isEmpty()) {
                QJsonObject obj = arr.at(0).toObject();
                double lat = obj.value("lat").toString().toDouble();
                double lon = obj.value("lon").toString().toDouble();
                QString displayName = obj.value("display_name").toString();

                QJsonObject addrObj = obj.value("address").toObject();
                QString country = addrObj.value("country").toString("");
                QString city = addrObj.value("city").toString(addrObj.value("town").toString(addrObj.value("village").toString("")));
                QString road = addrObj.value("road").toString("");
                QString house = addrObj.value("house_number").toString("");

                QString fullAddr = QString("%1, %2, %3 %4 (%5, %6)")
                                       .arg(country, city, road, house, QString::number(lat, 'f', 4), QString::number(lon, 'f', 4));
                QString shortAddr = city + (road.isEmpty() ? "" : ", " + road);

                if (isPointA) m_tempShortA = shortAddr;
                else m_tempShortB = shortAddr;

                emit locationFound(lat, lon, fullAddr, shortAddr, isPointA, displayName);
            }
        }
        reply->deleteLater();
    });
}

//пошук кліком
void RouteManager::getAddressFromCoords(double lat, double lon, bool isPointA)
{
    QString urlStr = QString("https://nominatim.openstreetmap.org/reverse?format=json&addressdetails=1&lat=%1&lon=%2").arg(lat).arg(lon);
    QNetworkRequest request((QUrl(urlStr)));
    request.setHeader(QNetworkRequest::UserAgentHeader, m_userAgent);

    QNetworkReply *reply = m_networkManager->get(request);
    connect(reply, &QNetworkReply::finished, this, [this, reply, isPointA, lat, lon]() {
        if (reply->error() == QNetworkReply::NoError) {
            QJsonDocument doc = QJsonDocument::fromJson(reply->readAll());
            QJsonObject obj = doc.object();
            QJsonObject addrObj = obj.value("address").toObject();

            QString country = addrObj.value("country").toString("");
            QString city = addrObj.value("city").toString(addrObj.value("town").toString(addrObj.value("village").toString("")));
            QString road = addrObj.value("road").toString("");
            QString house = addrObj.value("house_number").toString("");

            QString fullAddr = QString("%1, %2, %3 %4 (%5, %6)")
                                   .arg(country, city, road, house, QString::number(lat, 'f', 4), QString::number(lon, 'f', 4));
            QString shortAddr = city + (road.isEmpty() ? "" : ", " + road);

            if (isPointA) m_tempShortA = shortAddr;
            else m_tempShortB = shortAddr;

            emit addressFromCoordsFound(fullAddr, shortAddr, isPointA);
        }
        reply->deleteLater();
    });
}

//будування маршруту
void RouteManager::fetchRoute(double latA, double lonA, double latB, double lonB)
{
    QString urlStr = QString("https://router.project-osrm.org/route/v1/driving/%1,%2;%3,%4?overview=full&geometries=geojson")
    .arg(QString::number(lonA, 'f', 6), QString::number(latA, 'f', 6),
         QString::number(lonB, 'f', 6), QString::number(latB, 'f', 6));

    QNetworkRequest request((QUrl(urlStr)));
    QNetworkReply *reply = m_networkManager->get(request);

    connect(reply, &QNetworkReply::finished, this, [this, reply]() {
        if (reply->error() == QNetworkReply::NoError) {
            QJsonDocument doc = QJsonDocument::fromJson(reply->readAll());
            QJsonObject root = doc.object();
            QJsonArray routes = root.value("routes").toArray();

            if (!routes.isEmpty()) {
                QJsonObject route = routes.at(0).toObject();
                double distance = route.value("distance").toDouble();
                QString distanceStr = QString::number(distance / 1000.0, 'f', 2) + " км";

                QJsonObject geometry = route.value("geometry").toObject();
                QJsonArray coordinates = geometry.value("coordinates").toArray();

                QVariantList pathPoints;
                for (int i = 0; i < coordinates.size(); ++i) {
                    QJsonArray point = coordinates.at(i).toArray();
                    double lon = point.at(0).toDouble();
                    double lat = point.at(1).toDouble();
                    pathPoints.append(QVariant::fromValue(QGeoCoordinate(lat, lon)));
                }

                //маршрут в історію
                saveRouteToHistory(m_tempShortA, m_tempShortB, distanceStr);

                emit routeFetched(pathPoints, distanceStr);
            }
        }
        reply->deleteLater();
    });
}

//локальна бд
void RouteManager::saveRouteToHistory(const QString &pointA, const QString &pointB, const QString &distance)
{
    m_lastSavedRoute = pointA + " -> " + pointB + " (" + distance + ")";

    QFile file("route_history.txt");
    if (file.open(QIODevice::Append | QIODevice::Text)) {
        QTextStream out(&file);
        out << "Маршрут: " << m_lastSavedRoute << " | Час запиту: "
            << QDateTime::currentDateTime().toString("yyyy-MM-dd hh:mm:ss") << "\n";
        file.close();
    }
    emit lastSavedRouteChanged();
}

//авточитання останнього запису
void RouteManager::loadRouteFromHistory()
{
    QFile file("route_history.txt");
    if (file.open(QIODevice::ReadOnly | QIODevice::Text)) {
        QTextStream in(&file);
        QString lastLine;
        while (!in.atEnd()) {
            QString line = in.readLine();
            if (!line.trimmed().isEmpty()) {
                lastLine = line;
            }
        }
        file.close();

        if (!lastLine.isEmpty()) {
            if (lastLine.contains("Маршрут: ") && lastLine.contains(" | Час запиту:")) {
                int start = lastLine.indexOf("Маршрут: ") + 9;
                int end = lastLine.indexOf(" | Час запиту:");
                m_lastSavedRoute = lastLine.mid(start, end - start);
            } else {
                m_lastSavedRoute = lastLine;
            }
        }
    }
}