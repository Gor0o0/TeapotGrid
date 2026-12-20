#include "../src/Media.h"
#include <QDebug>
#include <QGuiApplication>
#include <QImage>
#include <QPainter>
#include <QTemporaryDir>

int main(int argc,char **argv) {
    QGuiApplication app(argc,argv);
    QTemporaryDir d;
    const auto args=app.arguments();
    if (!d.isValid() || args.size()!=2) {
        qCritical()<<"usage: ocr-regression <original photo path>";
        return 2;
    }
    const auto input=args[1];
    const auto root=d.path()+"/assets/";
    auto import=[&](QString path){return Media::ingest({path},root,{},true,true);};
    auto extracted=[](const Map &p){
        auto sources=p["texts"].toList();
        return sources.isEmpty() ? QString() : sources.first().toMap()["text"].toString();
    };
    auto check=[](bool pass,const char *label) {
        if (!pass) { qCritical()<<"FAIL"<<label; exit(1); }
        qInfo()<<"PASS"<<label;
    };
    auto sample=import(input);
    qInfo().noquote()<<"recognized photo:"<<extracted(sample);
    check(extracted(sample).toLower()=="time to lock in","original JPEG: only the four English words");
    const auto layout=sample["slides"].toList().value(0).toMap();
    check(layout["layers"].toList().size()==1 &&
          layout["layers"].toList().value(0).toMap()["text"].toString().toLower()=="time to lock in",
          "separation creates exactly one editable text layer");
    const auto cleanFile=layout["image"].toMap()["file"].toString();
    QImage original(input),clean(root+cleanFile);
    check(!clean.isNull() && clean.size()==original.size() && clean!=original,"cleaned copy written");
    check(clean.copy(0,0,original.width(),100).convertToFormat(QImage::Format_RGB32)==
          original.copy(0,0,original.width(),100).convertToFormat(QImage::Format_RGB32),
          "no inpainting where the phantom label was read");
    auto manual=Media::region(root,sample["assets"].toList().last().toMap(),{0,.215,1,.17},false);
    check(!manual["words"].toList().isEmpty() && manual["words"].toList().first().toMap()["y"].toInt()>100,
          "manual OCR returns coordinates in original image");

    QImage mixed(1800,2200,QImage::Format_RGB32);
    mixed.fill(QColor("#ceddd9"));
    QPainter painter(&mixed);
    painter.setRenderHint(QPainter::Antialiasing);
    QFont font("DejaVu Sans");
    font.setPixelSize(148);
    font.setBold(true);
    painter.setFont(font);
    painter.setPen(QColor("#301f2e"));
    painter.drawText(QRect(0,285,1800,260),Qt::AlignCenter,"ГОРНЫЙ ВЕТЕР");
    font.setPixelSize(98);
    font.setBold(false);
    painter.setFont(font);
    painter.drawText(QRect(0,590,1800,190),Qt::AlignCenter,"FIELD NOTES");
    painter.drawText(QRect(0,900,1800,190),Qt::AlignCenter,"42");
    painter.end();
    check(mixed.save(d.filePath("mixed.png")),"fixture saved");
    const auto bilingual=import(d.filePath("mixed.png"));
    qInfo().noquote()<<"recognized bilingual:"<<extracted(bilingual);
    check(extracted(bilingual)=="ГОРНЫЙ ВЕТЕР\nFIELD NOTES\n42","genuine Cyrillic, English and short label retained");
    QImage blank(200,300,QImage::Format_RGB32);
    blank.fill(QColor("#f5ccbb"));
    check(blank.save(d.filePath("blank.png")),"blank fixture saved");
    const auto plain=import(d.filePath("blank.png"));
    check(extracted(plain).isEmpty() && plain["assets"].toList().size()==1,"blank photo remains untouched");
    return 0;
}
