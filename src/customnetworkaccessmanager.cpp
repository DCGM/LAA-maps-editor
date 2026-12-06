#include "customnetworkaccessmanager.h"
#include <QtGui>

CustomNetworkAccessManager::CustomNetworkAccessManager(QObject* parent)
    : QNetworkAccessManager(parent)
{
    m_userAgent = QString("LAA-maps-editor/%1 (+https://github.com/DCGM/LAA-maps-editor)").arg(GIT_VERSION);
    qDebug() << m_userAgent;

    // The QML engine creates one manager per thread and two disk caches must not share a directory.
    QString cacheDirectory = QStandardPaths::writableLocation(QStandardPaths::CacheLocation) + "/network";
    if (QThread::currentThread() != QCoreApplication::instance()->thread()) {
        cacheDirectory += "-worker";
    }
    QNetworkDiskCache* diskCache = new QNetworkDiskCache(this);
    diskCache->setCacheDirectory(cacheDirectory);
    setCache(diskCache);
}
