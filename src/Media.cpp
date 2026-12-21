#include "LocaleText.h"
#include "Media.h"
#include <QCoreApplication>
#include <QDir>
#include <QElapsedTimer>
#include <algorithm>
#include <array>
#include <QFileInfo>
#include <QImageReader>
#include <QProcess>
#include <QSaveFile>
#include <QTemporaryDir>
#include <QUuid>
#include <opencv2/imgproc.hpp>
#include <opencv2/photo.hpp>
namespace {
QString uid() { return QUuid::createUuid().toString(QUuid::Id128); }
QImage read(QString f) {
    QImageReader reader(f);
    reader.setDecideFormatFromContent(true);
    auto fmt = reader.format();
    if (fmt != "png" && fmt != "jpeg" && fmt != "webp")
        return {};
    auto size = reader.size();
    if (size.isEmpty() || qint64(size.width()) * size.height() > 24000000 || size.width() > 16000 ||
        size.height() > 16000)
        return {};
    reader.setAutoTransform(true);
    return reader.read();
}
Map previews(QString root, QString file, const QImage &img) {
    for (int side : {256, 1280}) {
        QImage view = img;
        if (img.width() > side || img.height() > side)
            view = img.scaled(side, side, Qt::KeepAspectRatio, Qt::SmoothTransformation);
        if (!view.save(root + file + "." + QString::number(side) + ".png"))
            return {{"error", QtUiText("Ошибка записи превью")}};
    }
    return {{"file", file}, {"w", img.width()}, {"h", img.height()}};
}
struct OcrWord {
    QRect box;
    QString text;
    double confidence;
};
struct OcrLine {
    QList<OcrWord> words;
    QRect box;
    QString normalized;
    double quality=0, mean=0, weakest=100;
    int pass=0, letters=0, symbols=0, mixed=0;
};
bool sameRegion(const QRect &a, const QRect &b) {
    auto intersection=a.intersected(b);
    return intersection.height()*2>=qMin(a.height(),b.height()) &&
           intersection.width()*2>=qMin(a.width(),b.width()) &&
           qAbs(a.center().y()-b.center().y())*4<=qMax(a.height(),b.height())*3;
}
void scoreLine(OcrLine &line) {
    int latin=0, cyrillic=0, latinWords=0, cyrillicWords=0;
    for (const auto &w : line.words) {
        line.box |= w.box;
        bool wordLatin=false, wordCyrillic=false;
        for (const auto ch : w.text) {
            if (ch.isLetterOrNumber()) {
                line.normalized += ch.toCaseFolded();
                ++line.letters;
            } else if (!ch.isSpace()) ++line.symbols;
            if (ch.script()==QChar::Script_Latin) { ++latin; wordLatin=true; }
            if (ch.script()==QChar::Script_Cyrillic) { ++cyrillic; wordCyrillic=true; }
        }
        latinWords+=wordLatin;
        cyrillicWords+=wordCyrillic;
        line.mixed+=wordLatin && wordCyrillic;
        line.mean+=w.confidence;
        line.weakest=qMin(line.weakest,w.confidence);
    }
    line.mean/=line.words.size();
    line.quality=line.mean*.75 + line.weakest*.25 - line.mixed*14;
    // Do not reject bilingual lines, but down-rank an isolated, weak
    // word from another alphabet when a coherent reading is available.
    if (latin && cyrillic && qMin(latinWords,cyrillicWords)==1 && line.weakest<78)
        line.quality-=5;
    if (line.letters<line.symbols) line.quality-=14;
}
Map recognize(QImage img, QPoint offset) {
    QTemporaryDir d;
    if (!d.isValid() || img.isNull())
        return {{"error", QtUiText("Ошибка временного каталога OCR")}};
    const auto originalSize=img.size();
    if (qMax(img.width(),img.height())>2400)
        img=img.scaled(2400,2400,Qt::KeepAspectRatio,Qt::SmoothTransformation);
    const auto gray=img.convertToFormat(QImage::Format_Grayscale8);
    cv::Mat grayMat(gray.height(),gray.width(),CV_8UC1,
                    const_cast<uchar*>(gray.constBits()),gray.bytesPerLine());
    cv::Mat dark;
    cv::setNumThreads(1);
    const double pivot=cv::threshold(grayMat,dark,0,255,cv::THRESH_BINARY|cv::THRESH_OTSU);
    // Treat only the darkest strokes as ink on textured light photographs.
    // The original and plain grayscale remain available for light text.
    cv::threshold(grayMat,dark,qBound(1.,pivot*.85,245.),255,cv::THRESH_BINARY);
    QImage darkInk(dark.data,dark.cols,dark.rows,qsizetype(dark.step),QImage::Format_Grayscale8);
    QString bin=QCoreApplication::applicationDirPath()+"/ocr/tesseract.exe";
    const bool bundled=QFile::exists(bin);
    if (!bundled) bin="tesseract";
    auto env=QProcessEnvironment::systemEnvironment();
    env.insert("OMP_THREAD_LIMIT","1");
    if (bundled)
        env.insert("TESSDATA_PREFIX",QFileInfo(bin).absolutePath()+"/tessdata");
    QList<OcrLine> candidates;
    QElapsedTimer timer;
    timer.start();
    bool success=false, languageMissing=false;
    const std::array<QImage,3> inputs{img,gray,darkInk};
    for (int pass=0; pass<int(inputs.size()); ++pass) {
        if (timer.elapsed()>48000 || !inputs[pass].save(d.filePath("crop.png")))
            break;
        QProcess proc;
        proc.setProcessEnvironment(env);
        proc.setWorkingDirectory(d.path());
        const auto langs=pass==0 ? "rus+eng" : "eng+rus";
        proc.start(bin,{"crop.png","stdout","-l",langs,"--psm","11","-c","tessedit_create_tsv=1"});
        if (!proc.waitForStarted(2000) || !proc.waitForFinished(qMax(1000,50000-int(timer.elapsed())))) {
            proc.kill();
            proc.waitForFinished(1000);
            break;
        }
        if (proc.exitCode()!=0 || proc.exitStatus()!=QProcess::NormalExit) continue;
        success=true;
        languageMissing |= proc.readAllStandardError().contains("Failed loading language");
        QString last;
        OcrLine current;
        auto finish=[&]{
            if (current.words.isEmpty()) return;
            current.pass=pass;
            scoreLine(current);
            if (current.letters && current.words.size()<=100)
                candidates << current;
            current=OcrLine{};
        };
        for (auto line : QString::fromUtf8(proc.readAllStandardOutput()).split('\n')) {
            auto c=line.split('\t');
            if (c.size()<12 || c[0]!="5" || c[11].trimmed().isEmpty()) continue;
            const auto row=c.mid(2,3).join(':');
            if (row!=last) finish();
            if (candidates.size()>600) break;
            last=row;
            const auto box=QRect(c[6].toInt(),c[7].toInt(),c[8].toInt(),c[9].toInt()).intersected(img.rect());
            if (!box.isEmpty())
                current.words << OcrWord{box,c[11].trimmed(),c[10].toDouble()};
        }
        finish();
    }
    if (!success)
        return {{"error", QtUiText("Не удалось запустить распознавание текста. Проверьте установку Tesseract.")}};
    QList<OcrLine> qualified;
    for (auto line : candidates) {
        int agreement=0;
        for (const auto &other : candidates)
            if (other.pass!=line.pass && other.normalized==line.normalized && sameRegion(line.box,other.box))
                agreement |= 1<<other.pass;
        // A short code or lone digit is legitimate, but requires agreement;
        // don't erase markings guessed from a single noisy appearance.
        const bool strong=line.weakest>=78 && line.mean>=88 &&
            (line.letters>=3 || agreement) && !line.mixed;
        const bool corroborated=agreement && line.weakest>=55 && line.mean>=76 && !line.mixed;
        if (!strong && !corroborated) continue;
        line.quality+=agreement ? 10 : 0;
        // Prefer boxes from the processed image when equally confident:
        // typically they hug letters more tightly, improving inpainting.
        if (line.pass==2) line.quality+=.5;
        qualified << line;
    }
    std::stable_sort(qualified.begin(),qualified.end(),[](const auto &a,const auto &b){return a.quality>b.quality;});
    QList<OcrLine> accepted;
    for (const auto &line : qualified) {
        if (std::none_of(accepted.cbegin(),accepted.cend(),[&](const auto &other){return sameRegion(line.box,other.box);}))
            accepted << line;
    }
    std::stable_sort(accepted.begin(),accepted.end(),[](const auto &a,const auto &b){
        return a.box.top()==b.box.top() ? a.box.left()<b.box.left() : a.box.top()<b.box.top();
    });
    const auto sx=double(originalSize.width())/img.width(), sy=double(originalSize.height())/img.height();
    QStringList texts;
    List words;
    int row=0;
    for (const auto &line : accepted) {
        QStringList parts;
        ++row;
        for (const auto &word : line.words) {
            const auto b=QRectF(word.box.x()*sx,word.box.y()*sy,word.box.width()*sx,word.box.height()*sy)
                .toAlignedRect().intersected(QRect(QPoint{},originalSize)).translated(offset);
            parts << word.text;
            words << Map{{"x", b.x()},{"y", b.y()},{"w", b.width()},{"h", b.height()},
                         {"row",QString::number(row)},{"confidence",word.confidence},{"text",word.text}};
        }
        texts << parts.join(' ');
    }
    Map result{{"words",words},{"text",texts.join('\n')}};
    if (languageMissing) result["warning"]=QtUiText("Доступны не все языки распознавания (русский и английский).");
    return result;
}
// Work on a detached, auto-oriented copy. A failed photo never contributes
// partial slides or overlays. Only the masked pixels are written back.
bool eraseWords(QImage &image, const QList<QRect> &boxes) {
    cv::setNumThreads(1);
    image = image.convertToFormat(QImage::Format_ARGB32);
    if (image.isNull()) return false;
    for (const auto &box : boxes) {
        const auto roi=box.adjusted(-24,-24,24,24).intersected(image.rect());
        QImage patch=image.copy(roi).convertToFormat(QImage::Format_RGB888);
        if (patch.isNull()) return false;
        cv::Mat input(patch.height(),patch.width(),CV_8UC3,patch.bits(),patch.bytesPerLine());
        cv::Mat mask=cv::Mat::zeros(input.size(),CV_8UC1), result;
        // Neighbouring captions must not bleed back into the restored edges.
        for (auto other : boxes) {
            auto cut=other.intersected(roi).translated(-roi.topLeft());
            if (!cut.isEmpty())
                mask(cv::Rect(cut.x(),cut.y(),cut.width(),cut.height())).setTo(255);
        }
        if (cv::countNonZero(mask) >= roi.width()*roi.height()*.94) return false;
        // Telea can leave bright seams even in a perfectly solid field.
        // Use the exact colour only if every known pixel in the patch agrees.
        cv::Scalar mean, deviation;
        cv::meanStdDev(input,mean,deviation,~mask);
        if (deviation[0]<.001 && deviation[1]<.001 && deviation[2]<.001)
            result=cv::Mat(input.size(),input.type(),mean);
        else
            cv::inpaint(input,mask,result,3,cv::INPAINT_TELEA);
        if (result.empty()) return false;
        for(int y=box.top();y<=box.bottom();++y) {
            auto dst=reinterpret_cast<QRgb*>(image.scanLine(y));
            const auto rgb=result.ptr<cv::Vec3b>(y-roi.y());
            for(int x=box.left();x<=box.right();++x) {
                if(qAlpha(dst[x])!=255) return false;
                const auto &v=rgb[x-roi.x()];
                dst[x]=qRgb(v[0],v[1],v[2]);
            }
        }
    }
    return true;
}
Map separatePhoto(const QImage &image, const Map &asset, QString working) {
    const auto words=asset["words"].toList();
    if (words.isEmpty() || words.size()>350) return {};
    QList<QRect> boxes;
    List layers;
    int masked=0;
    for (int i=0; i<words.size();) {
        const auto row=words[i].toMap()["row"];
        QRect bounds;
        QStringList parts;
        double confidence=0;
        int luminance=0, samples=0;
        while(i<words.size() && words[i].toMap()["row"]==row) {
            auto w=words[i++].toMap();
            QRect word(w["x"].toInt(),w["y"].toInt(),w["w"].toInt(),w["h"].toInt());
            if (word.isEmpty() || !image.rect().contains(word)) return {};
            confidence+=w["confidence"].toDouble();
            const int pad=qBound(2,word.height()/10,14);
            auto box=word.adjusted(-pad,-pad,pad,pad).intersected(image.rect());
            masked+=box.width()*box.height();
            if (masked>qMin(3000000,image.width()*image.height()*4/10)) return {};
            boxes << box;
            bounds |= word;
            parts << w["text"].toString();
            for (int x=box.left(); x<=box.right(); x+=qMax(1,box.width()/60)){
                luminance+=qGray(image.pixel(x,box.top()))+qGray(image.pixel(x,box.bottom()));
                samples+=2;
            }
        }
        if (confidence<30*parts.size() || layers.size()>=80) return {};
        auto line=Project::recognizedLine(parts.join(' '),bounds,image.size(),
                        QColor(luminance>samples*135 ? "#291d27" : "#fff9f0"));
        if (line.isEmpty()) return {};
        layers << line;
    }
    QImage clean=image;
    try {
        if (!eraseWords(clean,boxes)) return {};
    } catch (const cv::Exception &) { return {}; }
    const auto file=uid()+".png";
    if (clean.save(working+file)) {
        auto result=previews(working,file,clean);
        if (!result.contains("error")) {
            result["name"]="Очищен · "+asset["name"].toString();
            result["original"]=asset["file"];
            auto slide=Project::slide(result);
            slide["layers"]=layers;
            return slide;
        }
    }
    for (const auto &suffix : {"",".256.png",".1280.png"})
        QFile::remove(working+file+suffix);
    return {};
}
} // namespace
Map Media::ingest(QStringList paths, QString root, QString post, bool ocr, bool separate,
                  std::function<void(int,int)> progress) {
    List assets, texts, slides;
    int index=0;
    QStringList noText, failed;
    QString warning;
    if (!post.trimmed().isEmpty())
        texts << Map{{"source", "Telegram"}, {"text", post}};
    if (!QDir().mkpath(root))
        return {{"error", QtUiText("Папка недоступна")}};
    QTemporaryDir staged(root + ".import-XXXXXX");
    if (!staged.isValid())
        return {{"error", QtUiText("Не удалось создать временную папку импорта")}};
    const auto working = staged.path() + "/";
    for (QString path : paths) {
        ++index;
        if (progress) progress(index,paths.size());
        QImage img = read(path);
        if (img.isNull())
            return {{"error", QtUiText("Файл повреждён, слишком большой или формат не подходит: ") +
                                  QFileInfo(path).fileName()}};
        QImageReader reader(path);
        reader.setDecideFormatFromContent(true);
        QString fmt = QString::fromLatin1(reader.format());
        QString file = uid() + "." + (fmt == "jpeg" ? "jpg" : fmt);
        if (!QFile::copy(path, working + file))
            return {{"error", QtUiText("Не удалось скопировать оригинал")}};
        auto a = previews(working, file, img);
        if (a.contains("error"))
            return a;
        a["name"] = QFileInfo(path).fileName();
        if (ocr || separate) {
            auto t = recognize(img, {});
            if (t.contains("error"))
                warning = t["error"].toString();
            if (t.contains("warning"))
                warning = t["warning"].toString();
            if (!t["text"].toString().isEmpty()) {
                a["words"] = t["words"];
                t["file"] = file;
                t["source"] = "OCR • " + QFileInfo(path).fileName();
                texts << t;
            }
        }
        Map slide;
        if (separate) {
            if (a["words"].toList().isEmpty()) noText << QString::number(index);
            else {
                slide=separatePhoto(img,a,working);
                if (slide.isEmpty()) failed << QString::number(index);
            }
        }
        if (!slide.isEmpty()) {
            assets << slide["image"];
            a["name"]="Оригинал · "+a["name"].toString();
        } else slide=Project::slide(a);
        assets << a;
        slides << slide;
    }
    if (!noText.isEmpty() || !failed.isEmpty()) {
        auto numbers=[](QStringList items){ return items.mid(0,6).join(", ")+(items.size()>6?"…":""); };
        if (!noText.isEmpty()) warning+=QtUiText(" Нет текста OCR на фото № ")+numbers(noText)+".";
        if (!failed.isEmpty()) warning+=QtUiText(" Не удалось надёжно разделить фото № ")+numbers(failed)+".";
        warning=warning.trimmed()+QtUiText(" Оставлены оригиналы без наложения. Выберите «Область OCR».");
    }
    QStringList moved;
    const auto stagedFiles=QDir(working).entryList(QDir::Files | QDir::NoSymLinks);
    for (const auto &file : stagedFiles) {
        if (!QFile::rename(working + file, root + file)) {
            for (const auto &ours : moved)
                QFile::remove(root + ours);
            return {{"error", QtUiText("Не удалось записать импорт. Существующий проект не изменён.")}};
        }
        moved << file;
    }
    return {{"assets", assets}, {"slides", slides}, {"texts", texts}, {"warning", warning}};
}
Map Media::region(QString root, Map a, QRectF rect, bool heal) {
    auto img = read(root + a["file"].toString());
    if (img.isNull())
        return {{"error", QtUiText("Оригинал недоступен")}};
    QRect box = QRectF(rect.x() * img.width(), rect.y() * img.height(), rect.width() * img.width(),
                       rect.height() * img.height())
                    .normalized()
                    .toAlignedRect()
                    .intersected(img.rect());
    if (box.width() < 3 || box.height() < 3)
        return {{"error", QtUiText("Выделите прямоугольник мышью")}};
    if (!heal) {
        auto t = recognize(img.copy(box), box.topLeft());
        t["source"] = "OCR • область";
        t["file"] = a["file"];
        if (!t.contains("error") && t["text"].toString().isEmpty())
            return {{"error", QtUiText("В выделении не найден текст.")}};
        return t;
    }
    if (box.width() * box.height() > img.width() * img.height() * .40)
        return {{"error", QtUiText("Выделите меньшую область для восстановления")}};
    try {
        cv::setNumThreads(1);
        auto roi = box.adjusted(-32, -32, 32, 32).intersected(img.rect());
        QImage patch = img.copy(roi).convertToFormat(QImage::Format_RGB888);
        cv::Mat input(patch.height(), patch.width(), CV_8UC3, patch.bits(), patch.bytesPerLine());
        cv::Mat mask = cv::Mat::zeros(input.size(), CV_8UC1), output;
        cv::Rect sel(box.x() - roi.x(), box.y() - roi.y(), box.width(), box.height());
        mask(sel).setTo(255);
        cv::inpaint(input, mask, output, 3, cv::INPAINT_TELEA);
        img = img.convertToFormat(QImage::Format_ARGB32);
        for (int y = 0; y < box.height(); ++y) {
            auto row = reinterpret_cast<QRgb *>(img.scanLine(y + box.y())) + box.x();
            auto rgb = output.ptr<cv::Vec3b>(sel.y + y) + sel.x;
            for (int x = 0; x < box.width(); ++x)
                row[x] = qRgba(rgb[x][0], rgb[x][1], rgb[x][2], qAlpha(row[x]));
        }
        QString file = uid() + ".png";
        if (!img.save(root + file)) {
            QFile::remove(root + file);
            return {{"error", QtUiText("Ошибка записи PNG")}};
        }
        auto result = previews(root, file, img);
        if (result.contains("error")) {
            QFile::remove(root + file);
            QFile::remove(root + file + ".256.png");
            QFile::remove(root + file + ".1280.png");
        } else {
            const auto name=a["name"].toString();
            result["name"] = name.isEmpty() ? QString("Очищенный фон") : QString("Очищен · ") + name;
        }
        return result;
    } catch (const cv::Exception &) {
        return {{"error", QtUiText("Не удалось восстановить область")}};
    }
}
Map Media::exportSlides(QString root, List slides, QString destination, int only) {
    if (destination.isEmpty())
        return {{"error", QtUiText("Не выбрана папка.")}};
    if (slides.isEmpty() || only < -1 || only >= slides.size())
        return {{"error", QtUiText("Нет слайдов для экспорта.")}};
    if (!QDir().mkpath(destination))
        return {{"error", QtUiText("Не удалось открыть папку назначения. Выберите другую папку.")}};
    QDir parent(destination);
    QTemporaryDir staged(parent.absoluteFilePath(".teapotgrid-export-XXXXXX"));
    if (!staged.isValid())
        return {{"error", QtUiText("В эту папку нельзя записать файлы. Выберите другую папку.")}};
    int count = 0;
    for (int i = 0; i < slides.size(); i++) {
        if (only >= 0 && i != only)
            continue;
        const auto s = slides.at(i).toMap();
        const auto img = Project::render(read(root + s.value("image").toMap().value("file").toString()), s);
        if (img.isNull())
            return {{"error", QString(QtUiText("Не удалось прочитать фон слайда %1. Проверьте исходник или замените фон.")).arg(i + 1)}};
        QSaveFile f(staged.filePath(QString("%1.png").arg(i + 1, 3, 10, QChar('0'))));
        if (!f.open(QIODevice::WriteOnly) || !img.save(&f, "PNG") || !f.commit())
            return {{"error", QString(QtUiText("Не удалось записать слайд %1. Проверьте свободное место или выберите другую папку.")).arg(i + 1)}};
        ++count;
    }
    const auto name = "TeapotGrid-" + uid().left(8);
    const auto dir = parent.absoluteFilePath(name);
    if (!parent.rename(QFileInfo(staged.path()).fileName(), name))
        return {{"error", QtUiText("Не удалось сохранить папку со слайдами. Выберите другую папку и повторите.")}};
    staged.setAutoRemove(false);
    return {{"path",dir}, {"count", count}};
}
