#include <QBuffer>
#include <QSortFilterProxyModel>
#include <QtTest>

#include "igc.h"

class TestIgc : public QObject {
    Q_OBJECT

private:
    QList<Fix*> fixes(const IgcFile& igc)
    {
        QList<Fix*> result;
        for (IgcEvent* ev : igc.events()) {
            if (ev->getEventType() == IgcEvent::FIX) {
                result.append(static_cast<Fix*>(ev));
            }
        }
        return result;
    }

private slots:
    void greenLogger()
    {
        // real file, ends with a stray 0x04 byte (EOT of the download protocol)
        IgcFile igc;
        QVERIFY(igc.load(QFINDTESTDATA("data/green-logger.igc")));
        QCOMPARE(igc.date(), QDate(2026, 5, 23));
        QCOMPARE(igc.competitionId(), QString("CMT019"));
        QList<Fix*> list = fixes(igc);
        QCOMPARE(list.size(), 8);
        Fix* first = list.first();
        QCOMPARE(first->getTimestamp(), QTime(13, 1, 34));
        QCOMPARE(first->getLat(), 49 + 21.787 / 60);
        QCOMPARE(first->getLon(), 16 + 47.247 / 60);
        QCOMPARE(first->getValid(), true);
        QCOMPARE(first->getPressureAlt(), 608.0);
        QCOMPARE(first->getAlt(), 608.0);
    }

    void truncatedRecordIsSkipped()
    {
        IgcFile igc;
        QVERIFY(igc.load(QFINDTESTDATA("data/truncated.igc")));
        QCOMPARE(fixes(igc).size(), 1);
    }

    void emptyFiles_data()
    {
        QTest::addColumn<QString>("file");
        QTest::newRow("empty") << "data/empty.igc";
        QTest::newRow("one byte") << "data/one-byte.igc";
    }

    void emptyFiles()
    {
        QFETCH(QString, file);
        IgcFile igc;
        QVERIFY(igc.load(QFINDTESTDATA(file)));
        QCOMPARE(igc.rowCount(), 0);
    }

    void badHeaderKeepsFixes_data()
    {
        QTest::addColumn<QByteArray>("from");
        QTest::addColumn<QByteArray>("to");
        QTest::addColumn<QDate>("date");
        QTest::newRow("date with a name") << QByteArray("HFDTE230526") << QByteArray("HFDTEDATE:230526,01")
                                          << QDate(2026, 5, 23);
        QTest::newRow("unknown date") << QByteArray("HFDTE230526") << QByteArray("HSDTEUnknown") << QDate();
        QTest::newRow("bad altimeter setting") << QByteArray("HFDTE230526")
                                               << QByteArray("HFDTE230526\nHFATSALTIMETERSETTING:abc") << QDate(2026, 5, 23);
        QTest::newRow("datum without a code") << QByteArray("HFDTM100GPSDATUM:WGS84") << QByteArray("HFDTMGPSDATUM:WGS84")
                                              << QDate(2026, 5, 23);
    }

    void badHeaderKeepsFixes()
    {
        QFETCH(QByteArray, from);
        QFETCH(QByteArray, to);
        QFETCH(QDate, date);

        QFile file(QFINDTESTDATA("data/green-logger.igc"));
        QVERIFY(file.open(QIODevice::ReadOnly));
        QByteArray content = file.readAll();
        QVERIFY(content.contains(from));
        content.replace(from, to);
        QBuffer buffer(&content);
        QVERIFY(buffer.open(QIODevice::ReadOnly));

        IgcFile igc;
        QVERIFY(igc.load(&buffer));
        QCOMPARE(igc.date(), date);
        QCOMPARE(fixes(igc).size(), 8);
    }

    // a view on the model (here a proxy) must see the new rows of load() and clear()
    void viewSeesLoadAndClear()
    {
        IgcFile igc;
        QSortFilterProxyModel view;
        view.setSourceModel(&igc);
        QCOMPARE(view.rowCount(), 0);

        QVERIFY(igc.load(QFINDTESTDATA("data/green-logger.igc")));
        QVERIFY(igc.rowCount() > 0);
        QCOMPARE(view.rowCount(), igc.rowCount());

        igc.clear();
        QCOMPARE(view.rowCount(), 0);
    }

    void missingFile()
    {
        IgcFile igc;
        QVERIFY(!igc.load(QString("does-not-exist.igc")));
    }

    void missingFileAfterGoodFile()
    {
        // the next import must not get the fixes of the previous file
        IgcFile igc;
        QVERIFY(igc.load(QFINDTESTDATA("data/green-logger.igc")));
        QCOMPARE(fixes(igc).size(), 8);
        QVERIFY(!igc.load(QString("does-not-exist.igc")));
        QCOMPARE(fixes(igc).size(), 0);
    }

    void pathWithUrlCharacters()
    {
        // a local path, not a URL: "#" and "?" are part of the folder name
        QTemporaryDir dir;
        QVERIFY(dir.isValid());
        QString folder = dir.path() + "/Race #2?";
        QVERIFY(QDir().mkpath(folder));
        QVERIFY(QFile::copy(QFINDTESTDATA("data/green-logger.igc"), folder + "/a.igc"));
        IgcFile igc;
        QVERIFY(igc.load(folder + "/a.igc"));
        QCOMPARE(fixes(igc).size(), 8);
    }
};

QTEST_GUILESS_MAIN(TestIgc)
#include "tst_igc.moc"
