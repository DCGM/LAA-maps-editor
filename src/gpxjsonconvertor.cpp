#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QtCore>
#include <QtXml>

#include "gpxjsonconvertor.h"

GpxJsonConvertor::GpxJsonConvertor(QObject* parent)
    : QObject(parent)
{
}

QString GpxJsonConvertor::gpxToJSONString(QUrl filename)
{
    return gpxToJSONString_local(filename.toLocalFile());
}

QString GpxJsonConvertor::gpxToJSONString_local(QString filename)
{

    QFile file(filename);

    if (!file.open(QIODevice::ReadOnly)) {
        qDebug() << "cannot open " << filename;
        return "{}";
    }

    QJsonArray points;
    QJsonArray poly;

    QDomDocument doc("gpx");
    doc.setContent(&file);

    QDomElement root = doc.documentElement();

    QDomNodeList wpts = root.elementsByTagName("wpt");
    for (int i = 0; i < wpts.length(); i++) {
        QDomElement e = wpts.at(i).toElement();

        QJsonObject item;
        item["lat"] = e.attribute("lat").toDouble();
        item["lon"] = e.attribute("lon").toDouble();
        item["alt"] = e.elementsByTagName("ele").at(0).toElement().text().toDouble();
        item["name"] = e.elementsByTagName("name").at(0).toElement().text();
        points.append(item);
    }

    QDomNodeList trks = root.elementsByTagName("trk");
    for (int i = 0; i < trks.length(); i++) {
        QDomElement e = trks.at(i).toElement();
        QDomNodeList pts = e.elementsByTagName("trkpt");

        QJsonArray polyPoints;
        for (int j = 0; j < pts.length(); j++) {
            QDomElement je = pts.at(j).toElement();
            QJsonObject latLon;
            latLon["lat"] = je.attribute("lat").toDouble();
            latLon["lon"] = je.attribute("lon").toDouble();
            polyPoints.append(latLon);
        }

        QJsonObject item;
        item["name"] = e.elementsByTagName("name").at(0).toElement().text();
        item["color"] = QString("FF0000");
        item["points"] = polyPoints;
        poly.append(item);
    }

    QJsonObject result;
    result["points"] = points;
    result["poly"] = poly;
    return QString::fromUtf8(QJsonDocument(result).toJson(QJsonDocument::Compact));
}
