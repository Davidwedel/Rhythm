QT += quick sensors

CONFIG += c++17

# You can make your code fail to compile if it uses deprecated APIs.
DEFINES += QT_DEPRECATED_WARNINGS

SOURCES += \
        main.cpp \
        shakedetector.cpp

HEADERS += \
        shakedetector.h

RESOURCES += qml.qrc

# Additional import path used to resolve QML modules in Qt Creator's code model
QML_IMPORT_PATH =

# Additional import path used to resolve QML modules just for Qt Quick Designer
QML_DESIGNER_IMPORT_PATH =

# Default rules for deployment.
qnx: target.path = /tmp/$${TARGET}/bin
else: unix:!android: target.path = /opt/$${TARGET}/bin
!isEmpty(target.path): INSTALLS += target

android {
    # Qt 5 uses androidextras, Qt 6 has JNI in core
    lessThan(QT_MAJOR_VERSION, 6) {
        QT += androidextras
    } else {
        QT += core-private
    }

    ANDROID_TARGET_SDK_VERSION = 30
    ANDROID_MIN_SDK_VERSION = 23

    ANDROID_PACKAGE_SOURCE_DIR = $$PWD/android

    DISTFILES += \
        android/AndroidManifest.xml \
        android/src/com/rhythm/bpm/OverlayService.java \
        android/src/com/rhythm/bpm/OverlayManager.java
}

ios {
    QMAKE_INFO_PLIST = ios/Info.plist
}
