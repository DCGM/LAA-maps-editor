#include <QFile>
#include <QTemporaryDir>
#include <QtTest>

#include "filereader.h"

class TestFileReader : public QObject {
    Q_OBJECT

private:
    QByteArray readFile(const QString& path)
    {
        QFile file(path);
        if (!file.open(QIODevice::ReadOnly)) {
            return QByteArray();
        }
        return file.readAll();
    }

private slots:
    void writeReplacesContent()
    {
        QTemporaryDir dir;
        QVERIFY(dir.isValid());
        QString path = dir.filePath("track.json");
        FileReader reader;

        QVERIFY(reader.write(QUrl::fromLocalFile(path), "{\"points\":[1,2,3]}"));
        QCOMPARE(readFile(path), QByteArray("{\"points\":[1,2,3]}"));

        QVERIFY(reader.write(QUrl::fromLocalFile(path), "{}"));
        QCOMPARE(readFile(path), QByteArray("{}"));
    }

    void writeUTF8ReplacesContent()
    {
        QTemporaryDir dir;
        QVERIFY(dir.isValid());
        QString path = dir.filePath("export.kml");
        FileReader reader;

        QVERIFY(reader.writeUTF8(QUrl::fromLocalFile(path), QString("Bačov").toUtf8()));
        QCOMPARE(readFile(path), QString("Bačov").toUtf8());
    }

    void writeToMissingDirFails()
    {
        QTemporaryDir dir;
        QVERIFY(dir.isValid());
        QUrl url = QUrl::fromLocalFile(dir.filePath("missing/track.json"));
        FileReader reader;

        QVERIFY(!reader.write(url, "{}"));
        QVERIFY(!reader.writeUTF8(url, "{}"));
        QVERIFY(!QFile::exists(url.toLocalFile()));
    }

    void failedWriteKeepsOldFile()
    {
        QTemporaryDir dir;
        QVERIFY(dir.isValid());
        QString path = dir.filePath("track.json");
        FileReader reader;
        QVERIFY(reader.write(QUrl::fromLocalFile(path), "old content"));

        // The file stays writable, only its directory is read-only: a safe save cannot create its temporary file
        // there, so it must fail and keep the old content.
        QFile::Permissions dirPermissions = QFile::permissions(dir.path());
        QVERIFY(QFile::setPermissions(dir.path(), QFile::ReadOwner | QFile::ExeOwner));
        QFile probe(dir.filePath("probe"));
        if (probe.open(QIODevice::WriteOnly)) {
            probe.close();
            probe.remove();
            QFile::setPermissions(dir.path(), dirPermissions);
            QSKIP("Running as a user who can write into a read-only directory");
        }

        bool written = reader.write(QUrl::fromLocalFile(path), "new content");
        bool writtenUTF8 = reader.writeUTF8(QUrl::fromLocalFile(path), "new content");
        QFile::setPermissions(dir.path(), dirPermissions);

        QVERIFY(!written);
        QVERIFY(!writtenUTF8);
        QCOMPARE(readFile(path), QByteArray("old content"));
    }
};

QTEST_GUILESS_MAIN(TestFileReader)
#include "tst_filereader.moc"
