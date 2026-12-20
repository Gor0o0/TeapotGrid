#pragma once
#include <QImage>
#include <QPainter>
#include <QSize>
#include <QVariant>
using Map = QVariantMap;
using List = QVariantList;

// Stored values are independent of the platform and the window size.
// Text is measured on a virtual page 1000 units wide.
namespace Project {
Map make(QString title);
Map layer(QString text = {});
Map slide(Map asset);
Map recognizedLine(QString text, QRect box, QSize image, QColor ink);
bool valid(const Map &p);
QRectF textRect(const Map &layer, double ratio);
QRectF background(Map slide);
Map move(Map slide, int index, double x, double y, bool snap);
void draw(QPainter &p, const Map &layer, double ratio);
QImage render(QImage source, Map slide);
} // namespace Project
