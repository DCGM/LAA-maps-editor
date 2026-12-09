#include <QFile>
#include <QGuiApplication>
#include <QQuickItem>
#include <QQuickView>
#include <QQuickWindow>
#include <QTextStream>
#include <QtCore/QTranslator>
#include <QtDebug>
#include <QtGui>
#include <QtQml>

#include "filereader.h"
#include "gpxjsonconvertor.h"
#include "igc.h"
#include "imagesaver.h"
#include "kmljsonconvertor.h"
#include "networkaccessmanagerfactory.h"
#include "screenshotsteps.h"
#include "worldfileimageprovider.h"

#if RUN_TESTS
#include <QtQuickTest/quicktest.h>
#endif

// turns on logging of context (file+line number) in c++
#define QT_MESSAGELOGCONTEXT

void myMessageHandler(QtMsgType type, const QMessageLogContext& context,
    const QString& msg)
{
    const QDateTime now = []() {
        const QDateTime local = QDateTime::currentDateTime();
        return local.toOffsetFromUtc(local.offsetFromUtc());
    }();

    QString txt;

    // never destroyed: Qt logs after main() returns (plugins unloaded in exit handlers)
    static QMutex* outFileMutex = new QMutex();
    static QFile* outFile = new QFile();

    QTextStream std_out(stdout, QIODevice::WriteOnly);
    QTextStream std_err(stderr, QIODevice::WriteOnly);

    switch (type) {
    case QtDebugMsg:
        txt = QString("%1 [D] %2:%3 @ %4(): %5")
                  .arg(now.toString(Qt::ISODate))
                  .arg(context.file)
                  .arg(context.line)
                  .arg(context.function)
                  .arg(msg);
        std_out << txt << Qt::endl;
        break;
    case QtWarningMsg:
        txt = QString("%1 [W]: %2:%3 @ %4(): %5")
                  .arg(now.toString(Qt::ISODate))
                  .arg(context.file)
                  .arg(context.line)
                  .arg(context.function)
                  .arg(msg);
        std_out << txt << Qt::endl;
        break;
    case QtCriticalMsg:
        txt = QString("%1 [C]: %2:%3 @ %4(): %5")
                  .arg(now.toString(Qt::ISODate))
                  .arg(context.file)
                  .arg(context.line)
                  .arg(context.function)
                  .arg(msg);
        std_err << txt << Qt::endl;
        break;
    case QtFatalMsg:
        txt = QString("%1 [F]: %2:%3 @ %4(): %5")
                  .arg(now.toString(Qt::ISODate))
                  .arg(context.file)
                  .arg(context.line)
                  .arg(context.function)
                  .arg(msg);
        std_err << txt << Qt::endl;
        abort();
    default:
        txt = QString("%1 [O]: %2:%3 @ %4(): %5")
                  .arg(now.toString(Qt::ISODate))
                  .arg(context.file)
                  .arg(context.line)
                  .arg(context.function)
                  .arg(msg);
        std_err << txt << Qt::endl;
        break;
    }

    QMutexLocker locker(outFileMutex);
    if (!outFile->isOpen()) {
#if defined(Q_OS_LINUX)
        const QString logDir = QStandardPaths::writableLocation(QStandardPaths::AppDataLocation);
        if (!QDir(logDir).exists())
            QDir().mkpath(logDir);
        outFile->setFileName(logDir + QDir::separator() + "editor.log");
#elif defined(Q_OS_WIN) || defined(Q_OS_WIN32) || defined(Q_OS_WIN64)
        outFile->setFileName("editor.log");
#else
        outFile->setFileName("editor.log");
#endif
        if (!outFile->open(QIODevice::WriteOnly | QIODevice::Append | QIODevice::Text)) {
            std_err << "Failed to open log file: " << outFile->errorString() << Qt::endl;
            return;
        }
    }

    QTextStream ts(outFile);
    ts << txt << Qt::endl;
    outFile->flush();
}

int main(int argc, char* argv[])
{

#if RUN_TESTS
    QTEST_SET_MAIN_SOURCE_PATH
    return quick_test_main(argc, argv, "atest-editor", QUICK_TEST_SOURCE_DIR);
#else

    QGuiApplication app(argc, argv);
    QQmlApplicationEngine engine;
    QObject::connect(&engine, &QQmlApplicationEngine::quit, &app, &QGuiApplication::quit);

    app.setOrganizationName("Brno University of Technology");
    app.setOrganizationDomain("fit.vutbr.cz");
    app.setApplicationName("LAA Maps Editor");

    //    qSetMessagePattern("[%{type}] %{time MM-dd hh:mm:ss}  %{file}:%{line} @ %{function}(): %{message}");

    qInstallMessageHandler(myMessageHandler);

#if defined(Q_OS_LINUX)
    qDebug() << QStandardPaths::writableLocation(
                    QStandardPaths::AppDataLocation)
            + QDir::separator() + "editor.log";
#endif

    //    qDebug() << "app.libraryPaths() "  << app.libraryPaths();
    //    qDebug() << "engine.importPathList()" << engine.importPathList();
    //    qDebug() << "engine.pluginPathList()" << engine.pluginPathList();

    qmlRegisterType<ImageSaver>("cz.mlich", 1, 0, "ImageSaver");
    qmlRegisterType<FileReader>("cz.mlich", 1, 0, "FileReader");
    qmlRegisterType<IgcFile>("cz.mlich", 1, 0, "IgcFile");
    qmlRegisterType<KmlJsonConvertor>("cz.mlich", 1, 0, "KmlJsonConvertor");
    qmlRegisterType<GpxJsonConvertor>("cz.mlich", 1, 0, "GpxJsonConvertor");

    QTranslator translator;
    QTranslator qtbasetranslator;

    if (translator.load(QLocale(), QLatin1String("editor"), QLatin1String("_"), QLatin1String("."))) {
        app.installTranslator(&translator);
        engine.rootContext()->setContextProperty("localeBcp", QLocale::system().bcp47Name());
    } else if (translator.load(QLocale(), QLatin1String("editor"), QLatin1String("_"), QLibraryInfo::path(QLibraryInfo::TranslationsPath))) {
        qDebug() << QLibraryInfo::path(QLibraryInfo::TranslationsPath) << QLocale::system().bcp47Name();

        app.installTranslator(&translator);
        engine.rootContext()->setContextProperty("localeBcp",
            QLocale::system().bcp47Name());
    } else {
        qDebug() << "translation.load() failed - falling back to English";
        if (translator.load(QLatin1String("editor_en_US"), "./")) {
            app.installTranslator(&translator);
        } else if (translator.load(QLatin1String("editor_en_US"), QCoreApplication::applicationDirPath())) {
            app.installTranslator(&translator);
        } else if (translator.load(QLatin1String("editor_en_US"), QLibraryInfo::path(QLibraryInfo::TranslationsPath))) {
            app.installTranslator(&translator);
        }

        engine.rootContext()->setContextProperty("localeBcp", "en");
    }

    engine.rootContext()->setContextProperty("builddate",
        QString::fromLocal8Bit(__DATE__));
    engine.rootContext()->setContextProperty("buildtime",
        QString::fromLocal8Bit(__TIME__));
    engine.rootContext()->setContextProperty("version",
        QString::fromLocal8Bit(GIT_VERSION));

    qDebug() << "Starting build " << QString::fromLocal8Bit(GIT_VERSION) << " "
             << QString::fromLocal8Bit(__DATE__) << " "
             << QString::fromLocal8Bit(__TIME__);
    qDebug() << "Qt" << qVersion();
    qDebug() << QSslSocket::supportsSsl()
             << QSslSocket::sslLibraryBuildVersionString()
             << QSslSocket::sslLibraryVersionString();

    NetworkAccessManagerFactory namFactory;

    engine.setNetworkAccessManagerFactory(&namFactory);
    engine.rootContext()->setContextProperty(
        "QStandardPathsApplicationFilePath",
        QFileInfo(QCoreApplication::applicationFilePath()).dir().absolutePath());
    //    engine.rootContext()->setContextProperty("QStandardPathsApplicationFilePath",
    //    QFileInfo( QCoreApplication::applicationFilePath()
    //    ).dir().absolutePath().left(QFileInfo(
    //    QCoreApplication::applicationFilePath() ).dir().absolutePath().size()-4)
    //    );
    engine.rootContext()->setContextProperty(
        "QStandardPathsHomeLocation",
        QStandardPaths::standardLocations(QStandardPaths::HomeLocation)[0]);

    engine.addImageProvider(QStringLiteral("worldfile"), new WorldFileImageProvider());
    engine.load(QUrl(QStringLiteral("qrc:/src/qml/MainWindow.qml")));

    QObject* topLevel = engine.rootObjects().value(0);
    QQuickWindow* window = qobject_cast<QQuickWindow*>(topLevel);
    if (window) {
        window->setIcon(QIcon(":/images/editor64.png"));
        window->show();
    }

    // For tests: run the screenshot steps from tests/screenshots.steps, then quit.
    const QString stepsFile = QString::fromLocal8Bit(qgetenv("EDITOR_SCREENSHOT_STEPS"));
    if (!stepsFile.isEmpty() && window) {
        const QString outputDir = QString::fromLocal8Bit(qgetenv("EDITOR_SCREENSHOT_DIR"));
        ScreenshotSteps* steps = new ScreenshotSteps(window, topLevel, outputDir);
        if (!steps->load(stepsFile)) {
            return 1;
        }
        steps->start();
    }

    return app.exec();
#endif
}
