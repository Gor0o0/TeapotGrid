#pragma once
#include "Project.h"
#include <QQuickPaintedItem>
class TypePreview : public QQuickPaintedItem {
    Q_OBJECT
    Q_PROPERTY(QVariantList layers MEMBER layers NOTIFY changed)
  public:
    TypePreview() {
        connect(this, &TypePreview::changed, this, [this] { update(); });
    }
    void paint(QPainter *p) override {
        if (width() <= 0 || height() <= 0)
            return;
        p->scale(width() / 1000, width() / 1000);
        const auto ratio = height() / width();
        for (const auto &value : layers) {
            const auto layer = value.toMap();
            if (!layer.value("text").toString().isEmpty())
                Project::draw(*p, layer, ratio);
        }
    }
  signals:
    void changed();

  private:
    List layers;
};
