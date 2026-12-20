#pragma once
#ifndef TG_TEST
#error Offline URL tests only
#endif
// All DNS results and HTTP payloads in this branch are synthetic. Never open a socket.
void fixtureTransfer(const QUrl &url, Download &d) {
    QFile trace("direct.log");
    if(!trace.open(QIODevice::Append))qFatal("direct trace");
    trace.write(url.toEncoded()+"\n");
    const QString path=url.path();
    if(url.host()!="gallery.example.org")qFatal("unexpected URL in offline test");
    const QHostAddress synthetic(0x20212223);
    d.pin=selectAddress({synthetic});
    if(path=="/mixed")d.pin=selectAddress({synthetic,QHostAddress("10.0.0.1")});
    if(path=="/interface")d.pin=selectAddress({synthetic},{synthetic});
    if(d.pin.isNull()){d.error="Нет публичного адреса.";return;}
    auto peer=path=="/rebind"?QHostAddress(0x20212224):synthetic;
    QByteArray ip=peer.toString().toLatin1();
    QByteArray local=path=="/self"?ip:QByteArray("192.0.2.1");
    if(beforeRequest(&d,ip.data(),local.data(),443,0)!=CURL_PREREQFUNC_OK)return;
    d.status=200;
    d.mime="image/jpeg; charset=binary";
    if(path=="/html"){d.mime="text/html";d.body="<html>Not media</html>";return;}
    if(path=="/video"){d.mime="video/mp4";d.body="test";return;}
    if(path=="/denied"){d.status=403;return;}
    if(path=="/redirect"){d.status=302;return;}
    if(path=="/bad"){d.body="<img src='not-fetched'>";return;}
    if(path=="/large"){char b=0;collect(&b,1,byteLimit+1,&d);return;}
    if(path=="/slow"){d.error="Истекло время ожидания сайта.";return;}
    if(path=="/png" || path=="/mismatch" || path=="/webp" || path=="/dimensions"){
        QByteArray bytes;
        QBuffer out(&bytes);
        out.open(QIODevice::WriteOnly);
        auto format=path=="/webp"?"webp":"png";
        d.mime=path=="/mismatch"?"image/jpeg":"image/"+QString(format);
        QImage im(path=="/dimensions"?16001:32,24,QImage::Format_RGB32);
        im.fill(Qt::darkCyan);
        if(!im.save(&out,format))qFatal("encode");
        d.body=bytes;
        return;
    }
    QFile image(path=="/second"?"two.jpg":"one.jpg");
    if(!image.open(QIODevice::ReadOnly))qFatal("missing synthetic image");
    auto bytes=image.readAll();
    collect(bytes.data(),1,bytes.size(),&d);
}
