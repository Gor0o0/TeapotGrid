#pragma once
#include "Project.h"
#include <functional>
namespace Media {
QString postPath(QString input);
Map parse(const QString &html);
Map fetch(QString link, QString temp);
Map ingest(QStringList paths, QString root, QString post, bool ocr, bool separate = false,
           std::function<void(int,int)> progress = {});
Map region(QString root, Map asset, QRectF rect, bool heal);
Map exportSlides(QString root, List slides, QString destination, int only);
} // namespace Media
