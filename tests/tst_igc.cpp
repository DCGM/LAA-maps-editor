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

    void missingFile()
    {
        IgcFile igc;
        QVERIFY(!igc.load(QString("does-not-exist.igc")));
    }
};

QTEST_GUILESS_MAIN(TestIgc)
#include "tst_igc.moc"
