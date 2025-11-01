#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QDebug>

#include "shakedetector.h"
#include "audioleveldetector.h"
#include "frequencyanalyzer.h"

#ifdef Q_OS_ANDROID
#include <QCoreApplication>
#include <QtCore/private/qandroidextras_p.h>
#endif

int main(int argc, char *argv[])
{
    QCoreApplication::setAttribute(Qt::AA_EnableHighDpiScaling);

    QGuiApplication app(argc, argv);

    QQmlApplicationEngine engine;

    ShakeDetector shakeDetector;

#ifdef Q_OS_ANDROID
    // Request microphone permission on Android before creating AudioLevelDetector
    auto result = QtAndroidPrivate::requestPermission("android.permission.RECORD_AUDIO");
    if (result.result() == QtAndroidPrivate::Authorized) {
        qDebug() << "Microphone permission granted";
    } else {
        qDebug() << "Microphone permission denied";
    }
#endif

    AudioLevelDetector audioLevelDetector;
    FrequencyAnalyzer frequencyAnalyzer;

    engine.rootContext()->setContextProperty("shakeDetector", &shakeDetector);
    engine.rootContext()->setContextProperty("audioLevelDetector", &audioLevelDetector);
    engine.rootContext()->setContextProperty("frequencyAnalyzer", &frequencyAnalyzer);

    const QUrl url(QStringLiteral("qrc:/main.qml"));
    QObject::connect(&engine, &QQmlApplicationEngine::objectCreated,
                     &app, [url](QObject *obj, const QUrl &objUrl) {
        if (!obj && url == objUrl)
            QCoreApplication::exit(-1);
    }, Qt::QueuedConnection);
    engine.load(url);

    return app.exec();
}
