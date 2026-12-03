#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QtTest>

#include "gpxjsonconvertor.h"
#include "kmljsonconvertor.h"

class TestImport : public QObject {
    Q_OBJECT

private:
    QJsonObject parse(const QString& json)
    {
        QJsonParseError error;
        QJsonDocument doc = QJsonDocument::fromJson(json.toUtf8(), &error);
        if (error.error != QJsonParseError::NoError) {
            qWarning() << error.errorString() << json;
        }
        return doc.object();
    }

private slots:
    void kmlEdgeCases()
    {
        KmlJsonConvertor conv;
        QString json = conv.kmlToJSONString_local(QFINDTESTDATA("data/edge.kml"));
        QJsonObject root = parse(json);
        QVERIFY(!root.isEmpty());

        QJsonArray points = root["points"].toArray();
        QCOMPARE(points.size(), 2);
        QCOMPARE(points[0].toObject()["name"].toString(), QString("TP1 \"Mill\" \\ Bačov"));
        QCOMPARE(points[0].toObject()["lat"].toDouble(), 49.38268534488437);
        QCOMPARE(points[0].toObject()["lon"].toDouble(), 16.839208602905273);
        QCOMPARE(points[0].toObject()["alt"].toDouble(), 312.5);
        QCOMPARE(points[1].toObject()["lat"].toDouble(), -52.1234567);
        QCOMPARE(points[1].toObject()["lon"].toDouble(), -1.2345678);

        QJsonArray poly = root["poly"].toArray();
        QCOMPARE(poly.size(), 2);
        QCOMPARE(poly[0].toObject()["name"].toString(), QString("Zone \"A\""));
        QCOMPARE(poly[0].toObject()["color"].toString(), QString("ff0000ff"));
        QCOMPARE(poly[0].toObject()["closed"].toBool(), true);
        QJsonArray ring = poly[0].toObject()["points"].toArray();
        QCOMPARE(ring.size(), 4);
        QCOMPARE(ring[1].toObject()["lat"].toDouble(), 49.1234567);
        QCOMPARE(ring[1].toObject()["lon"].toDouble(), 16.2234567);
        QCOMPARE(poly[1].toObject()["points"].toArray().size(), 2);
        QVERIFY(!poly[1].toObject().contains("closed"));
    }

    void kmlRealExport()
    {
        KmlJsonConvertor conv;
        QJsonObject root = parse(conv.kmlToJSONString_local(QFINDTESTDATA("data/testovaci_export.kml")));
        QJsonArray points = root["points"].toArray();
        QVERIFY(points.size() > 5);
        QCOMPARE(points[0].toObject()["name"].toString(), QString("KBT Krizovatka Kulirov"));
        QCOMPARE(points[0].toObject()["lat"].toDouble(), 49.38268534488437);
        QCOMPARE(points[0].toObject()["lon"].toDouble(), 16.839208602905273);
    }

    void gpxEdgeCases()
    {
        GpxJsonConvertor conv;
        QString json = conv.gpxToJSONString_local(QFINDTESTDATA("data/edge.gpx"));
        QJsonObject root = parse(json);
        QVERIFY(!root.isEmpty());

        QJsonArray points = root["points"].toArray();
        QCOMPARE(points.size(), 2);
        QCOMPARE(points[0].toObject()["name"].toString(), QString("TP1 \"Mill\" \\ Bačov"));
        QCOMPARE(points[0].toObject()["lat"].toDouble(), 49.38153463317409);
        QCOMPARE(points[0].toObject()["lon"].toDouble(), 16.713380813598633);
        QCOMPARE(points[0].toObject()["alt"].toDouble(), 312.5);
        QCOMPARE(points[1].toObject()["alt"].toDouble(), 0.0);
        QCOMPARE(points[1].toObject()["lat"].toDouble(), -52.1234567);

        QJsonArray poly = root["poly"].toArray();
        QCOMPARE(poly.size(), 1);
        QCOMPARE(poly[0].toObject()["name"].toString(), QString("Track \"1\""));
        QCOMPARE(poly[0].toObject()["color"].toString(), QString("FF0000"));
        QCOMPARE(poly[0].toObject()["points"].toArray().size(), 2);
    }

    void missingFile()
    {
        KmlJsonConvertor kml;
        GpxJsonConvertor gpx;
        QCOMPARE(kml.kmlToJSONString_local("does-not-exist.kml"), QString("{}"));
        QCOMPARE(gpx.gpxToJSONString_local("does-not-exist.gpx"), QString("{}"));
    }
};

QTEST_GUILESS_MAIN(TestImport)
#include "tst_import.moc"
