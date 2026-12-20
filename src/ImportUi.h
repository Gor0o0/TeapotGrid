#pragma once

#include <QCache>
#include <QClipboard>
#include <QFileInfo>
#include <QGuiApplication>
#include <QImageReader>
#include <QMimeData>
#include <QMutex>
#include <QQuickImageProvider>
#include <QUrl>
#include <QVariantList>

// The QML grid receives opaque keys, never filesystem paths or remote URLs.
// Qt serializes Image provider work on its asynchronous loader thread.
class QueuePhotos final : public QQuickImageProvider {
    QMutex mutex;
    QHash<QString,QString> paths;
    QCache<QString,QImage> small{12*1024*1024};
public:
    QueuePhotos(): QQuickImageProvider(Image, ForceAsynchronousImageLoading) {}
    void replace(QHash<QString,QString> names) {
        QMutexLocker lock(&mutex);
        paths.swap(names);
        if (paths.isEmpty()) small.clear();
    }
    QImage requestImage(const QString &id,QSize *size,const QSize &requested) override {
        const int side=requested.width()>192 ? 400 : 176;
        const QString key=id+"-"+QString::number(side);
        QString path;
        {
            QMutexLocker lock(&mutex);
            path=paths.value(id);
            if(path.isEmpty())return {};
            if(auto image=small.object(key)){
                if(size)*size=image->size();
                return *image;
            }
        }
        QImageReader reader(path);
        reader.setDecideFormatFromContent(true);
        const auto f=reader.format();
        if(f!="jpeg" && f!="png" && f!="webp")return {};
        auto bounds=reader.size();
        if(bounds.isEmpty() || bounds.width()>16000 || bounds.height()>16000 ||
           qint64(bounds.width())*bounds.height()>24000000)return {};
        if(bounds.width()>side || bounds.height()>side){
            auto target=bounds.scaled(side,side,Qt::KeepAspectRatio);
            reader.setScaledSize(target.expandedTo({1,1}));
        }
        reader.setAutoTransform(true);
        auto image=reader.read();
        if(image.isNull())return {};
        if(image.width()>side || image.height()>side)
            image=image.scaled(side,side,Qt::KeepAspectRatio,Qt::SmoothTransformation);
        if(size)*size=image.size();
        QMutexLocker lock(&mutex);
        if(paths.value(id)==path)
            small.insert(key,new QImage(image),int(image.sizeInBytes()));
        return image;
    }
};

class ImportUi final : public QObject {
    Q_OBJECT
    Q_PROPERTY(QVariantList rows READ rows NOTIFY updated)
    QVariantList items;
    QHash<QString,QString> ids;
    quint64 serial=0;
public:
    QueuePhotos *const photos=new QueuePhotos; // QQmlEngine owns it.
    QVariantList rows() const {return items;}
    void sync(const QVariantList &pending) {
        QVariantList next;
        QHash<QString,QString> current, paths;
        for(const auto &v:pending) {
            const auto url=v.toUrl();
            if(!url.isLocalFile())continue;
            const auto path=url.toLocalFile();
            QString id=ids.value(path);
            if(id.isEmpty())id=QString::number(++serial);
            paths.insert(id,path);
            current.insert(path,id);
            next<<QVariantMap{{"key",id},{"name",QFileInfo(path).fileName()}};
        }
        if (items==next) return;
        ids.swap(current);
        photos->replace(std::move(paths));
        items=next;
        emit updated();
    }
    Q_INVOKABLE QString pastedText() const {
        const auto *data=QGuiApplication::clipboard()->mimeData(QClipboard::Clipboard);
        return data && data->hasText()?data->text().trimmed():QString();
    }
signals:
    void updated();
};
