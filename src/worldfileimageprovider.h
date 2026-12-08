#ifndef WORLDFILEIMAGEPROVIDER_H
#define WORLDFILEIMAGEPROVIDER_H

#include <QImage>
#include <QMutex>
#include <QQuickImageProvider>

// Pieces of a big map image for WorldFileImage.qml: the image is decoded once, not once per piece.
// Id: "x,y,width,height/FILE_URL" for a piece, or "all/FILE_URL" for the whole image.
class WorldFileImageProvider : public QQuickImageProvider {
public:
    WorldFileImageProvider();
    QImage requestImage(const QString& id, QSize* size, const QSize& requestedSize) override;

private:
    QMutex m_mutex;
    QString m_fileName;
    QImage m_image;
};

#endif // WORLDFILEIMAGEPROVIDER_H
