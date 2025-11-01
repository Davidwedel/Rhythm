QT += quick sensors multimedia

CONFIG += c++17

# You can make your code fail to compile if it uses deprecated APIs.
DEFINES += QT_DEPRECATED_WARNINGS

SOURCES += \
        main.cpp \
        shakedetector.cpp \
        audioleveldetector.cpp \
        frequencyanalyzer.cpp

HEADERS += \
        shakedetector.h \
        audioleveldetector.h \
        frequencyanalyzer.h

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
    QT += core-private

    ANDROID_TARGET_SDK_VERSION = 30
    ANDROID_MIN_SDK_VERSION = 23

    ANDROID_PACKAGE_SOURCE_DIR = $$PWD/android

    DISTFILES += \
        android/AndroidManifest.xml
}

ios {
    QMAKE_INFO_PLIST = ios/Info.plist
}
