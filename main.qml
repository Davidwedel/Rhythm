import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15
import QtQuick.Shapes 1.15

ApplicationWindow {
    id: root
    visible: true
    width: 360
    height: 640
    title: qsTr("Rhythm")

    color: "#1a1a1a"

    SwipeView {
        id: swipeView
        anchors.fill: parent
        currentIndex: 0

        // BPM Page
        Item {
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
        }

        // Decibel Page
        Item {
            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 20
                spacing: 20

                Item {
                    Layout.fillHeight: true
                }

                // Decibel Display
                Item {
                    Layout.alignment: Qt.AlignHCenter
                    width: 300
                    height: 300

                    Canvas {
                        id: decibelCanvas
                        anchors.fill: parent
                        antialiasing: true

                        property real level: audioLevelDetector.level

                        onLevelChanged: requestPaint()

                        onPaint: {
                            var ctx = getContext("2d")
                            ctx.reset()

                            var centerX = width / 2
                            var centerY = height / 2
                            var radius = 130

                            // Draw base circle
                            ctx.strokeStyle = "#555555"
                            ctx.lineWidth = 4
                            ctx.beginPath()
                            ctx.arc(centerX, centerY, radius, 0, 2 * Math.PI)
                            ctx.stroke()

                            // Draw level arc
                            if (level > 0) {
                                var gradient = ctx.createLinearGradient(centerX - radius, centerY, centerX + radius, centerY)
                                gradient.addColorStop(0, "#4CAF50")
                                gradient.addColorStop(0.5, "#FFC107")
                                gradient.addColorStop(1, "#F44336")

                                ctx.strokeStyle = gradient
                                ctx.lineWidth = 8
                                ctx.lineCap = "round"
                                ctx.beginPath()
                                var startAngle = -Math.PI / 2
                                var endAngle = startAngle + (2 * Math.PI * level)
                                ctx.arc(centerX, centerY, radius, startAngle, endAngle)
                                ctx.stroke()
                            }
                        }
                    }

                    ColumnLayout {
                        anchors.centerIn: parent
                        spacing: 10

                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: audioLevelDetector.decibels.toFixed(0)
                            font.pixelSize: 100
                            font.bold: true
                            color: "#4CAF50"
                        }

                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: "dB"
                            font.pixelSize: 24
                            color: "#888888"
                        }
                    }
                }

                Item {
                    Layout.fillHeight: true
                }
            }
        }
    }

    PageIndicator {
        id: indicator
        count: swipeView.count
        currentIndex: swipeView.currentIndex
        anchors.bottom: parent.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottomMargin: 10

        delegate: Rectangle {
            width: 8
            height: 8
            radius: 4
            color: index === indicator.currentIndex ? "#4CAF50" : "#555555"
        }
    }
}
