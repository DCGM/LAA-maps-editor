#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QRegularExpression>
#include <QtCore>
#include <QtXml>

#include "kmljsonconvertor.h"

KmlJsonConvertor::KmlJsonConvertor(QObject* parent)
    : QObject(parent)
{
}

QString KmlJsonConvertor::kmlToJSONString(QUrl filename)
{
    return kmlToJSONString_local(filename.toLocalFile());
}

QString KmlJsonConvertor::kmlToJSONString_local(QString filename)
{

    QFile file(filename);

    if (!file.open(QIODevice::ReadOnly)) {
        qDebug() << "cannot open " << filename;
        return "{}";
    }

    QDomDocument doc("mydoc");
    doc.setContent(&file);

    QDomElement root = doc.documentElement();
    QDomNodeList nodes = root.elementsByTagName("Placemark");

    QJsonArray points;
    QJsonArray poly;

    for (int i = 0; i < nodes.length(); i++) {
        QDomElement placemarkEl = nodes.at(i).toElement();
        QString nodeName = placemarkEl.elementsByTagName("name").at(0).toElement().text();
        QString coordsString = placemarkEl.elementsByTagName("coordinates").at(0).toElement().text();
        QDomNodeList point = placemarkEl.elementsByTagName("Point");
        QDomNodeList linearRing = placemarkEl.elementsByTagName("LinearRing");
        QDomNodeList lineString = placemarkEl.elementsByTagName("LineString");
        QString color = placemarkEl.elementsByTagName("color").at(0).toElement().text();

        // tuples "longitude,latitude[,altitude]" separated by white space
        QStringList tuples = coordsString.split(QRegularExpression("\\s+"), Qt::SkipEmptyParts);
        QJsonArray coords;
        for (const QString& tuple : tuples) {
            QStringList values = tuple.split(',');
            if (values.size() < 2) {
                continue;
            }
            QJsonObject coord;
            coord["lat"] = values.at(1).toDouble();
            coord["lon"] = values.at(0).toDouble();
            coord["alt"] = values.size() > 2 ? values.at(2).toDouble() : 0.0;
            coords.append(coord);
        }

        if (point.length() > 0) {
            if (!coords.isEmpty()) {
                QJsonObject item = coords.at(0).toObject();
                item["name"] = nodeName;
                points.append(item);
            }
        } else if (linearRing.length() > 0 || lineString.length() > 0) {
            QJsonArray polyPoints;
            for (const QJsonValue& coord : coords) {
                QJsonObject latLon;
                latLon["lat"] = coord["lat"];
                latLon["lon"] = coord["lon"];
                polyPoints.append(latLon);
            }
            QJsonObject item;
            item["name"] = nodeName;
            item["color"] = color;
            item["points"] = polyPoints;
            if (linearRing.length() > 0) {
                item["closed"] = true;
            }
            poly.append(item);
        } else {
            qDebug() << nodeName << "unknown node";
        }
    }

    QJsonObject result;
    result["points"] = points;
    result["poly"] = poly;
    return QString::fromUtf8(QJsonDocument(result).toJson(QJsonDocument::Compact));
}
