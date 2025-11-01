import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15

ApplicationWindow {
    id: root
    visible: true
    width: 360
    height: 640
    title: qsTr("Rhythm BPM")

    color: "#1a1a1a"

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 20
        spacing: 20

        Item {
            Layout.fillHeight: true
        }

        // BPM Display
        Rectangle {
            id: bpmCircle
            Layout.alignment: Qt.AlignHCenter
            width: 280
            height: 280
            radius: 140
            color: "#2a2a2a"
            border.color: "#4CAF50"
            border.width: 4

            ColumnLayout {
                anchors.centerIn: parent
                spacing: 10

                Text {
                    id: bpmText
                    Layout.alignment: Qt.AlignHCenter
                    text: shakeDetector.bpm > 0 ? shakeDetector.bpm.toString() : "--"
                    font.pixelSize: 100
                    font.bold: true
                    color: "#4CAF50"
                }

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: "BPM"
                    font.pixelSize: 24
                    color: "#888888"
                }
            }

            // Red flash animation on shake
            SequentialAnimation {
                id: flashAnimation
                ParallelAnimation {
                    ColorAnimation {
                        target: bpmText
                        property: "color"
                        to: "#F44336"
                        duration: 100
                    }
                    ColorAnimation {
                        target: bpmCircle
                        property: "border.color"
                        to: "#F44336"
                        duration: 100
                    }
                    PropertyAnimation {
                        target: bpmCircle
                        property: "scale"
                        to: 1.1
                        duration: 100
                    }
                }
                ParallelAnimation {
                    ColorAnimation {
                        target: bpmText
                        property: "color"
                        to: "#4CAF50"
                        duration: 100
                    }
                    ColorAnimation {
                        target: bpmCircle
                        property: "border.color"
                        to: "#4CAF50"
                        duration: 100
                    }
                    PropertyAnimation {
                        target: bpmCircle
                        property: "scale"
                        to: 1.0
                        duration: 100
                    }
                }
            }

            Connections {
                target: shakeDetector
                function onShakeDetected() {
                    flashAnimation.restart()
                }
            }
        }

        // Sensitivity slider
        ColumnLayout {
            Layout.alignment: Qt.AlignHCenter
            Layout.fillWidth: true
            Layout.leftMargin: 40
            Layout.rightMargin: 40
            spacing: 5

            RowLayout {
                Layout.fillWidth: true
                Text {
                    text: "Sensitivity"
                    font.pixelSize: 14
                    color: "#cccccc"
                }
                Item { Layout.fillWidth: true }
                Text {
                    text: sensitivitySlider.value.toFixed(1)
                    font.pixelSize: 14
                    color: "#4CAF50"
                }
            }

            Slider {
                id: sensitivitySlider
                Layout.fillWidth: true
                from: 0.0
                to: 5.0
                value: shakeDetector.beatSensitivity
                stepSize: 0.1

                background: Rectangle {
                    x: sensitivitySlider.leftPadding
                    y: sensitivitySlider.topPadding + sensitivitySlider.availableHeight / 2 - height / 2
                    width: sensitivitySlider.availableWidth
                    height: 4
                    radius: 2
                    color: "#555555"

                    Rectangle {
                        width: sensitivitySlider.visualPosition * parent.width
                        height: parent.height
                        color: "#4CAF50"
                        radius: 2
                    }
                }

                handle: Rectangle {
                    x: sensitivitySlider.leftPadding + sensitivitySlider.visualPosition * (sensitivitySlider.availableWidth - width)
                    y: sensitivitySlider.topPadding + sensitivitySlider.availableHeight / 2 - height / 2
                    width: 20
                    height: 20
                    radius: 10
                    color: sensitivitySlider.pressed ? "#66BB6A" : "#4CAF50"
                }

                onValueChanged: {
                    shakeDetector.beatSensitivity = value
                }
            }
        }

        Item {
            Layout.fillHeight: true
        }
    }

    // Handle app state changes for Android overlay
    Connections {
        target: Qt.application
        function onStateChanged() {
            if (Qt.platform.os === "android") {
                if (Qt.application.state === Qt.ApplicationSuspended ||
                    Qt.application.state === Qt.ApplicationHidden) {
                    // App going to background - show overlay on Android
                    overlayManager.showOverlay(shakeDetector.bpm)
                } else if (Qt.application.state === Qt.ApplicationActive) {
                    // App coming to foreground - hide overlay
                    overlayManager.hideOverlay()
                }
            }
        }
    }

    // Update overlay when BPM changes (if in background)
    Connections {
        target: shakeDetector
        function onBpmChanged() {
            if (Qt.platform.os === "android" &&
                (Qt.application.state === Qt.ApplicationSuspended ||
                 Qt.application.state === Qt.ApplicationHidden)) {
                overlayManager.updateBpm(shakeDetector.bpm)
            }
        }
    }
}
