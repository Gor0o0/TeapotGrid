#pragma once
#include <QDir>
#include <QFile>
#include <QJsonDocument>
#include <QJsonObject>
#include <QPainter>
#include <QUrl>
#include <cmath>

inline void samples(QString dir) {
    QDir().mkpath(dir);
    QStringList paper = {"#f6dcc0", "#c1d9d5", "#eed3d9", "#f6d8a6", "#b7cfda"};
    QStringList mid = {"#d3765f", "#53948f", "#a26181", "#c48649", "#5a849e"};
    QStringList ink = {"#4a2135", "#173e46", "#3b2646", "#4b2b26", "#1f344e"};
    for (int i = 0; i < 10; ++i) {
        int k = i % 5;
        QImage img(1000, 1250, QImage::Format_RGB32);
        img.fill(QColor(paper[k]));
        QPainter p(&img);
        p.setRenderHint(QPainter::Antialiasing);
        p.setPen(Qt::NoPen);
        p.setBrush(QColor("#fffbdf"));
        p.drawEllipse(QPointF(620 - 55 * i, 620), 180, 180);
        for (int j = 0; j < 4; ++j) {
            QColor a(mid[k]), b(ink[k]);
            float v = j / 3.f;
            p.setBrush(QColor::fromRgbF(a.redF() * (1 - v) + v * b.redF(),
                                        a.greenF() * (1 - v) + v * b.greenF(),
                                        a.blueF() * (1 - v) + v * b.blueF()));
            QPolygonF points;
            points << QPointF(0, 1250);
            for (int x = 0; x <= 1000; x += 10)
                points << QPointF(x, 705 + j * 120 + 95 * sin(x / 195. + j * 2 + i) +
                                         42 * sin(x / 70. + i * 8 + j) + 8 * sin(x / 9. + i));
            points << QPointF(1000, 1250);
            p.drawPolygon(points);
        }
        p.setBrush(QColor(ink[k]));
        for (int h = 0; h < 26; ++h) {
            int x = h * 41, y = 1130 + 50 * sin(h / 4.) - 80 * cos(h / 7. + i);
            for (int t = 0; t < 6; t++)
                p.drawPolygon(QPolygonF{{double(x), y - 215. + t * 40},
                                        {x - 18. - t * 6, y - 135. + t * 40},
                                        {x + 18. + t * 6, y - 135. + t * 40}});
            p.drawRect(x - 4, y, 8, 180);
        }
        p.setPen(QPen(QColor(ink[k]), 4));
        for (int h = 0; h < 5; h++) {
            int x = 240 + 42 * h, y = 480 + int(35 * sin(h * 1.3));
            p.drawLine(x, y, x + 12, y + 6);
            p.drawLine(x + 12, y + 6, x + 22, y - 5);
        }
        p.setPen(QColor("#fff6e2"));
        QFont f("Arial");
        f.setBold(true);
        f.setPixelSize(28);
        f.setLetterSpacing(QFont::AbsoluteSpacing, 5);
        p.setFont(f);
        p.drawText(QRect(0, 1130, 1000, 80), Qt::AlignCenter,
                   QString("FIELD NOTES   /   %1").arg(i + 1, 2, 10, QChar('0')));
        p.end();
        img.save(dir + "/" + QString::number(i) + QStringList{".png", ".jpg", ".webp"}[i % 3]);
    }
}
