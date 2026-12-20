#pragma once
#ifndef TG_TEST
#error Synthetic X tests only
#endif

// No network fallthrough. The test reads this trace after the worker finishes.
Reply fixture(const QUrl &url) {
    const auto path=url.toString();
    QFile trace("requests.txt");
    if(!trace.open(QIODevice::Append))qFatal("trace");
    trace.write(path.toUtf8()+"\n");
    trace.close();
    if(path.startsWith("https://pbs.twimg.com/media/")){
        auto key=url.fileName().section('.',0,0);
        if(key=="denied")return {403,{}};
        if(key=="broken")return {200,"bad image"};
        QFile f("art/"+key+".jpg");
        if(!f.open(QIODevice::ReadOnly))qFatal("unknown image");
        return {200,f.readAll()};
    }
    const auto id=url.fileName();
    const auto vx=path=="https://api.vxtwitter.com/i/status/"+id;
    if(!vx && path!="https://api.fxtwitter.com/status/"+id)qFatal("unexpected provider");
    if(!vx){
        if(id=="21")return {503,"Service Unavailable"};
        if(id=="22")return {200,"{oops"};
        if(id=="23")return {0,{},"истекло время ожидания"};
        if(id=="24")return {200,R"({"code":500,"message":"API_FAIL"})"};
        if(id=="31")return {403,{}};
        if(id=="32")return {200,R"({"code":401,"message":"PRIVATE_TWEET"})"};
        if(id=="33")return {404,{}};
        if(id=="34")return {503,R"({"error":"login required"})"};
        if(id=="35")return {302,{}};
        if(id=="36")return {200,R"({"code":200,"tweet":{"author":{"protected":true}}})"};
        if(id=="37")return {429,{}};
        if(id=="38")return {200,R"({"error":{"message":"Post deleted"}})"};
        if(id=="51")return {200,R"({"tweet":null,"text":"This Tweet is unavailable"})"};
        if(id=="52")return {200,R"({"errors":[{"code":179}]})"};
        if(id=="53")return {200,"This post is unavailable"};
        if(id=="39")return {200,"<html>CAPTCHA</html>"};
    }
    if(vx && id=="45")return {404,{}};
    QJsonArray photos;
    for(const QString &key:QStringList{"C","A","D","B"}){
        QString image="https://pbs.twimg.com/media/"+key+".jpg";
        if(key=="A"){
            if(id=="41")image="https://pbs.twimg.com/media/denied.jpg";
            if(id=="42" || (id=="45" && !vx))image="https://pbs.twimg.com/media/broken.jpg";
            if(id=="43")image="https://pbs.twimg.com.other.invalid/media/A.jpg";
            if(id=="44")image="https://pbs.twimg.com/media/../avatar/A.jpg";
            if(id=="48")image="https://pbs.twimg.com/media/C?format=jpg&name=orig";
            if(id=="47")image="https://pbs.twimg.com/media/A.jpg?next=https://invalid.example";
        }
        if(id!="40")photos.append(QJsonObject{{"type",vx?"image":"photo"},{"url",image}});
    }
    if(id=="12"){
        photos.insert(1,QJsonObject{{"type","video"},{"url","https://invalid.example/video"}});
        photos.append(QJsonObject{{"type","mosaic_photo"},{"url","https://invalid.example/mosaic.jpg"}});
    }
    const auto actual=id=="46"?QString("123"):id;
    QJsonObject json{{"text",vx?"Закат над озером":"Четыре сезона\nСвет и тень"}};
    if(vx){
        json["tweetID"]=actual;
        json["combinedMediaUrl"]="https://invalid.example/grid.jpg";
        json["media_extended"]=photos;
    } else {
        json["id"]=actual;
        QJsonObject media{{"mosaic",QJsonObject{{"type","mosaic_photo"},{"url","https://invalid.example/grid.jpg"}}}};
        if(id=="11")media["photos"]=photos;
        else media["all"]=photos;
        json["media"]=media;
        json=QJsonObject{{"code",200},{"message","OK"},{"tweet",json}};
    }
    return {200,QJsonDocument(json).toJson()};
}
