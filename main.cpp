#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QDebug>

#include "shakedetector.h"

#ifdef Q_OS_ANDROID
#if QT_VERSION < QT_VERSION_CHECK(6, 0, 0)
    #include <QAndroidJniObject>
    #include <QAndroidJniEnvironment>
    #include <QtAndroid>
    using QJniObject = QAndroidJniObject;
    #define GET_ANDROID_CONTEXT() QtAndroid::androidContext().object()
#else
    #include <QJniObject>
    #include <QJniEnvironment>
    #include <QCoreApplication>
    #define GET_ANDROID_CONTEXT() QNativeInterface::QAndroidApplication::context()
#endif

class OverlayManager : public QObject
{
    Q_OBJECT
public:
    explicit OverlayManager(QObject *parent = nullptr) : QObject(parent) {}

    Q_INVOKABLE void showOverlay(int bpm) {
        QJniObject::callStaticMethod<void>(
            "com/rhythm/bpm/OverlayManager",
            "showOverlay",
            "(Landroid/content/Context;I)V",
            GET_ANDROID_CONTEXT(),
            static_cast<jint>(bpm)
        );
        qDebug() << "Showing overlay with BPM:" << bpm;
    }

    Q_INVOKABLE void hideOverlay() {
        QJniObject::callStaticMethod<void>(
            "com/rhythm/bpm/OverlayManager",
            "hideOverlay",
            "()V"
        );
        qDebug() << "Hiding overlay";
    }

    Q_INVOKABLE void updateBpm(int bpm) {
        QJniObject::callStaticMethod<void>(
            "com/rhythm/bpm/OverlayManager",
            "updateBpm",
            "(I)V",
            static_cast<jint>(bpm)
        );
    }

    Q_INVOKABLE void requestOverlayPermission() {
        QJniObject::callStaticMethod<void>(
            "com/rhythm/bpm/OverlayManager",
            "requestOverlayPermission",
            "(Landroid/content/Context;)V",
            GET_ANDROID_CONTEXT()
        );
    }
};

#else

class OverlayManager : public QObject
{
    Q_OBJECT
public:
    explicit OverlayManager(QObject *parent = nullptr) : QObject(parent) {}

    Q_INVOKABLE void showOverlay(int bpm) {
        Q_UNUSED(bpm)
        qDebug() << "Overlay not supported on this platform";
    }

    Q_INVOKABLE void hideOverlay() {
        qDebug() << "Overlay not supported on this platform";
    }

    Q_INVOKABLE void updateBpm(int bpm) {
        Q_UNUSED(bpm)
    }

    Q_INVOKABLE void requestOverlayPermission() {
        qDebug() << "Overlay permission not needed on this platform";
    }
};

#endif

int main(int argc, char *argv[])
{
    QCoreApplication::setAttribute(Qt::AA_EnableHighDpiScaling);

    QGuiApplication app(argc, argv);

    QQmlApplicationEngine engine;

    ShakeDetector shakeDetector;
    OverlayManager overlayManager;

    engine.rootContext()->setContextProperty("shakeDetector", &shakeDetector);
    engine.rootContext()->setContextProperty("overlayManager", &overlayManager);

    const QUrl url(QStringLiteral("qrc:/main.qml"));
    QObject::connect(&engine, &QQmlApplicationEngine::objectCreated,
                     &app, [url](QObject *obj, const QUrl &objUrl) {
        if (!obj && url == objUrl)
            QCoreApplication::exit(-1);
    }, Qt::QueuedConnection);
    engine.load(url);

#ifdef Q_OS_ANDROID
    // Request overlay permission on Android
    overlayManager.requestOverlayPermission();
#endif

    return app.exec();
}

#include "main.moc"
