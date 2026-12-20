#include "Project.h"
#include "StudioFonts.h"
#include <QFontMetricsF>
#include <QRegularExpression>
#include <cmath>

Map Project::make(QString title) {
    return {{"version", 1},     {"name", title},    {"done", false},   {"folder", ""},
            {"slides", List{}}, {"assets", List{}}, {"texts", List{}}, {"current", 0}};
}
Map Project::layer(QString text) {
    return {{"text", text}, {"size", 84},      {"x", 0.5},      {"y", 0.20},
            {"bold", true}, {"italic", false}, {"serif", true}, {"color", "#391e2c"},
            {"align", 1},   {"width", 0.90}};
}
Map Project::slide(Map a) {
    return {{"image", a}, {"zoom", 1.}, {"dx", 0.}, {"dy", 0.}, {"layers", List{layer()}}};
}
bool Project::valid(const Map &p) {
    auto slides = p.value("slides").toList();
    const int current = p.value("current").toInt();
    const bool explicitSlides = p.value("explicitSlides").toBool();
    if (p.value("version").toInt() != 1 || current < (explicitSlides ? -1 : 0) ||
        current >= slides.size())
        return false;
    List assets = p.value("assets").toList();
    const auto validateSlide = [&](const QVariant &v) {
        const auto slide = v.toMap();
        if (slide.value("layers").toList().isEmpty())
            return false;
        assets << slide.value("image");
        return true;
    };
    for (const auto &v : slides)
        if (!validateSlide(v)) return false;
    if (explicitSlides) {
        if (!validateSlide(p.value("draft"))) return false;
        const auto working = p.value("working").toMap();
        for (auto it = working.begin(); it != working.end(); ++it)
            if (!validateSlide(it.value())) return false;
        for (const auto &v : p.value("importDrafts").toList())
            if (!validateSlide(v)) return false;
    }
    for (auto v : assets) {
        auto a = v.toMap();
        if (!QRegularExpression("^[a-f0-9]{32}[.](png|jpg|webp)$")
                 .match(a["file"].toString())
                 .hasMatch() ||
            a["w"].toInt() <= 0 || a["h"].toInt() <= 0)
            return false;
    }
    return true;
}
namespace {
QFont fontFor(Map l) {
    QFont f(l["serif"].toBool() ?
#ifdef Q_OS_WIN
                                "Georgia"
                                : "Segoe UI"
#else
                                "DejaVu Serif"
                                : "DejaVu Sans"
#endif
    );
    const auto custom = StudioFonts::family(l.value("fontId").toString());
    if (!custom.isEmpty()) f.setFamily(custom);
    f.setPixelSize(qBound(8, l["size"].toInt(), 300));
    f.setBold(l["bold"].toBool());
    f.setItalic(l["italic"].toBool());
    f.setHintingPreference(QFont::PreferNoHinting);
    return f;
}
int flags(Map l) {
    return Qt::TextWrapAnywhere | Qt::TextWordWrap | Qt::AlignVCenter |
           (l["align"].toInt() == 0   ? Qt::AlignLeft
            : l["align"].toInt() == 1 ? Qt::AlignHCenter
                                      : Qt::AlignRight);
}
} // namespace
Map Project::recognizedLine(QString text, QRect box, QSize image, QColor ink) {
    auto layer = Project::layer(text);
    const double scale = 1000. / image.width();
    const auto center = QRectF(box).center();
    layer["x"] = center.x() / image.width();
    layer["y"] = center.y() / image.height();
    layer["color"] = ink.name();
    layer["serif"] = false;
    layer["bold"] = false;
    // Fit within the OCR row using the same virtual page and font as export.
    const double width = qMin(1000., box.width()*scale + 6.);
    int px = qBound(8, qRound(box.height()*scale*1.28), 300);
    layer["size"] = px;
    auto lineWidth = [&]{ return QFontMetricsF(fontFor(layer)).horizontalAdvance(text); };
    const auto advance = lineWidth();
    if (advance > width-2) {
        px = qMax(8, int(px*(width-2)/advance));
        layer["size"] = px;
    }
    if (lineWidth() > width+3) return {};
    layer["width"] = qMin(1., qMax(width, lineWidth()+4.)/1000.);
    return layer;
}
QRectF Project::textRect(const Map &l, double ratio) {
    double w = l.value("width").toDouble() * 1000;
    QFontMetricsF fm(fontFor(l));
    double h =
        fm.boundingRect(QRectF(0, 0, w, 100000), flags(l), l.value("text").toString()).height();
    h = qMax(h, fm.height());
    return {l.value("x").toDouble() * 1000 - w / 2, l.value("y").toDouble() * 1000 * ratio - h / 2,
            w, h};
}
QRectF Project::background(Map s) {
    double z = s["zoom"].toDouble();
    return {(1 - z) / 2 + s["dx"].toDouble(), (1 - z) / 2 + s["dy"].toDouble(), z, z};
}
Map Project::move(Map s, int index, double x, double y, bool snap) {
    auto a = s["image"].toMap();
    double r = a["h"].toDouble() / a["w"].toDouble();
    auto ls = s["layers"].toList();
    auto bounds = [&](Map l) {
        auto b = textRect(l, r);
        return QRectF(b.x() / 1000, b.y() / 1000 / r, b.width() / 1000, b.height() / 1000 / r);
    };
    QList<double> xs = {0, .5, 1}, ys = xs;
    for (int i = 0; i < ls.size(); ++i)
        if (i != index) {
            const auto layer = ls.at(i).toMap();
            if (layer.value("hidden").toBool() || layer.value("text").toString().trimmed().isEmpty())
                continue;
            auto b = bounds(layer);
            xs << b.left() << b.center().x() << b.right();
            ys << b.top() << b.center().y() << b.bottom();
        }
    auto b = index < 0 ? background(s) : bounds(ls[index].toMap());
    auto axis = [&](double &v, double w, const QList<double> &refs) {
        double best = .014, line = -1, delta = 0;
        if (snap)
            for (double ref : refs)
                for (double edge : {v - w / 2, v, v + w / 2})
                    if (std::abs(edge - ref) < best) {
                        best = std::abs(edge - ref);
                        line = ref;
                        delta = ref - edge;
                    }
        v += delta;
        if (index < 0)
            v = qBound(1 - w / 2, v, w / 2);
        else
            v = qBound(0., v, 1.);
        return line;
    };
    double gx = axis(x, b.width(), xs), gy = axis(y, b.height(), ys);
    return {{"x", x}, {"y", y}, {"gx", gx}, {"gy", gy}};
}
void Project::draw(QPainter &p, const Map &l, double r) {
    if (l.value("hidden").toBool())
        return;
    p.setRenderHint(QPainter::TextAntialiasing);
    p.setFont(fontFor(l));
    p.setPen(QColor(l.value("color").toString()));
    p.drawText(textRect(l, r), flags(l), l.value("text").toString());
}
QImage Project::render(QImage src, Map s) {
    if (src.isNull())
        return {};
    QImage result(src.size(), QImage::Format_ARGB32_Premultiplied);
    if (result.isNull())
        return {};
    result.fill(Qt::transparent);
    QPainter p(&result);
    p.setRenderHint(QPainter::SmoothPixmapTransform);
    auto b = background(s);
    p.drawImage(QRectF(b.x() * src.width(), b.y() * src.height(), b.width() * src.width(),
                       b.height() * src.height()),
                src);
    p.scale(src.width() / 1000., src.width() / 1000.);
    for (auto v : s["layers"].toList())
        draw(p, v.toMap(), double(src.height()) / src.width());
    return result;
}
