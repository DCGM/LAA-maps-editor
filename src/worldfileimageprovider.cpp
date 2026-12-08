#include "worldfileimageprovider.h"

#include <QMutexLocker>
#include <QUrl>
#include <QtDebug>

WorldFileImageProvider::WorldFileImageProvider()
    : QQuickImageProvider(QQuickImageProvider::Image)
{
}

QImage WorldFileImageProvider::requestImage(const QString& id, QSize* size, const QSize& requestedSize)
{
    Q_UNUSED(requestedSize)

    const qsizetype slash = id.indexOf(QLatin1Char('/'));
    if (slash < 0) {
        qWarning() << "worldfile image: bad id" << id;
        return QImage();
    }
    const QString rect = id.left(slash);
    const QUrl url(QUrl::fromPercentEncoding(id.mid(slash + 1).toUtf8()));
    const QString fileName = url.isLocalFile() ? url.toLocalFile() : url.toString();

    QMutexLocker locker(&m_mutex);
    if (fileName != m_fileName) {
        m_image = QImage(fileName);
        m_fileName = fileName;
        if (m_image.isNull()) {
            qWarning() << "worldfile image: cannot read" << fileName;
        }
    }

    QImage result;
    if (rect == QLatin1String("all")) {
        result = m_image;
    } else {
        const QStringList parts = rect.split(QLatin1Char(','));
        if (parts.size() != 4) {
            qWarning() << "worldfile image: bad rectangle" << rect;
            return QImage();
        }
        result = m_image.copy(parts[0].toInt(), parts[1].toInt(), parts[2].toInt(), parts[3].toInt());
    }
    if (size != nullptr) {
        *size = result.size();
    }
    return result;
}
