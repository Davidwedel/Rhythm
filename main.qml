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

        onCurrentIndexChanged: {
            // Stop all detectors
            shakeDetector.stop()
            audioLevelDetector.stop()
            frequencyAnalyzer.stop()

            // Start only the active page's detector
            if (currentIndex === 0) {
                shakeDetector.start()
            } else if (currentIndex === 1) {
                audioLevelDetector.start()
            } else if (currentIndex === 2) {
                frequencyAnalyzer.start()
            }
        }

        Component.onCompleted: {
            // Start the first page's detector
            shakeDetector.start()
        }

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

        // Frequency Analyzer Page
        Item {
            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 20
                spacing: 10

                // Root note selector
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10

                    Text {
                        text: "Root Note (Do):"
                        font.pixelSize: 16
                        color: "#cccccc"
                    }

                    ComboBox {
                        id: rootNoteCombo
                        Layout.preferredWidth: 100
                        model: ["C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"]
                        currentIndex: model.indexOf(frequencyAnalyzer.rootNote)

                        onCurrentTextChanged: {
                            frequencyAnalyzer.rootNote = currentText
                        }

                        background: Rectangle {
                            color: "#2a2a2a"
                            border.color: "#4CAF50"
                            border.width: 1
                            radius: 4
                        }

                        contentItem: Text {
                            text: rootNoteCombo.currentText
                            color: "#4CAF50"
                            font.pixelSize: 14
                            verticalAlignment: Text.AlignVCenter
                            leftPadding: 10
                        }

                        delegate: ItemDelegate {
                            width: rootNoteCombo.width
                            contentItem: Text {
                                text: modelData
                                color: "#cccccc"
                                font.pixelSize: 14
                                verticalAlignment: Text.AlignVCenter
                            }
                            background: Rectangle {
                                color: parent.highlighted ? "#3a3a3a" : "#2a2a2a"
                            }
                        }
                    }

                    Item { Layout.fillWidth: true }
                }

                // Sensitivity slider
                ColumnLayout {
                    Layout.fillWidth: true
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
                            text: freqSensitivitySlider.value.toFixed(1)
                            font.pixelSize: 14
                            color: "#4CAF50"
                        }
                    }

                    Slider {
                        id: freqSensitivitySlider
                        Layout.fillWidth: true
                        from: 0.0
                        to: 10.0
                        value: frequencyAnalyzer.sensitivity
                        stepSize: 0.5

                        background: Rectangle {
                            x: freqSensitivitySlider.leftPadding
                            y: freqSensitivitySlider.topPadding + freqSensitivitySlider.availableHeight / 2 - height / 2
                            width: freqSensitivitySlider.availableWidth
                            height: 4
                            radius: 2
                            color: "#555555"

                            Rectangle {
                                width: freqSensitivitySlider.visualPosition * parent.width
                                height: parent.height
                                color: "#4CAF50"
                                radius: 2
                            }
                        }

                        handle: Rectangle {
                            x: freqSensitivitySlider.leftPadding + freqSensitivitySlider.visualPosition * (freqSensitivitySlider.availableWidth - width)
                            y: freqSensitivitySlider.topPadding + freqSensitivitySlider.availableHeight / 2 - height / 2
                            width: 20
                            height: 20
                            radius: 10
                            color: freqSensitivitySlider.pressed ? "#66BB6A" : "#4CAF50"
                        }

                        onValueChanged: {
                            frequencyAnalyzer.sensitivity = value
                        }
                    }
                }

                // Frequency graph - waterfall style
                Rectangle {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    color: "#1a1a1a"
                    border.color: "#555555"
                    border.width: 1
                    radius: 4

                    // C2 = 65.4 Hz (MIDI 36), C5 = 523.3 Hz (MIDI 72)
                    // Horizontal lines (like lined paper) - C2 to C5 (36 semitones)
                    Column {
                        anchors.fill: parent
                        anchors.margins: 5
                        spacing: 0

                        Repeater {
                            model: ["C5", "B", "A#", "A", "G#", "G", "F#", "F", "E", "D#", "D", "C#",
                                    "C4", "B", "A#", "A", "G#", "G", "F#", "F", "E", "D#", "D", "C#",
                                    "C3", "B", "A#", "A", "G#", "G", "F#", "F", "E", "D#", "D", "C#",
                                    "C2"]

                            Item {
                                width: parent.width
                                height: parent.height / 37

                                // Horizontal line - thicker for C notes
                                Rectangle {
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: parent.width
                                    height: modelData.startsWith("C") ? 2 : 1
                                    color: modelData.startsWith("C") ? "#555555" : "#333333"
                                }

                                // Note label on left
                                Text {
                                    anchors.left: parent.left
                                    anchors.verticalCenter: parent.verticalCenter
                                    anchors.leftMargin: 5
                                    text: modelData
                                    font.pixelSize: 9
                                    font.bold: modelData.startsWith("C")
                                    color: modelData.startsWith("C") ? "#888888" : "#555555"
                                }
                            }
                        }
                    }

                    // Waterfall display - scrolling frequency history
                    Canvas {
                        id: waterfallCanvas
                        anchors.fill: parent
                        anchors.leftMargin: 40
                        anchors.rightMargin: 5
                        anchors.topMargin: 5
                        anchors.bottomMargin: 5

                        property int minMidi: 36  // C2
                        property int maxMidi: 72  // C5
                        property var history: []
                        property int maxHistorySlices: 150

                        Connections {
                            target: frequencyAnalyzer
                            function onDetectedNotesChanged() {
                                // Add current notes to history
                                var currentSlice = []
                                var notes = frequencyAnalyzer.detectedNotes
                                for (var i = 0; i < notes.length; i++) {
                                    currentSlice.push({
                                        frequency: notes[i].frequency,
                                        amplitude: notes[i].amplitude,
                                        octave: notes[i].octave
                                    })
                                }

                                waterfallCanvas.history.push(currentSlice)

                                // Keep only recent history
                                if (waterfallCanvas.history.length > waterfallCanvas.maxHistorySlices) {
                                    waterfallCanvas.history.shift()
                                }

                                waterfallCanvas.requestPaint()
                            }
                        }

                        onPaint: {
                            var ctx = getContext("2d")

                            // Clear canvas
                            ctx.fillStyle = "#1a1a1a"
                            ctx.fillRect(0, 0, width, height)

                            if (history.length === 0)
                                return

                            var sliceWidth = 2

                            // Draw each time slice from history
                            for (var sliceIdx = 0; sliceIdx < history.length; sliceIdx++) {
                                var timeSlice = history[sliceIdx]

                                // X position flows from left (old) to right (new)
                                var x = sliceIdx * sliceWidth

                                if (x >= width)
                                    break

                                // Draw all frequencies in this time slice
                                for (var i = 0; i < timeSlice.length; i++) {
                                    var note = timeSlice[i]
                                    var freq = note.frequency

                                    // Convert frequency to MIDI note number (fractional)
                                    var midiNote = 12 * Math.log2(freq / 440.0) + 69

                                    if (midiNote < minMidi || midiNote > maxMidi)
                                        continue

                                    // Y position (high notes at top)
                                    var normalizedY = (maxMidi - midiNote) / (maxMidi - minMidi)
                                    var y = Math.floor(normalizedY * height)

                                    // Color based on octave
                                    var color = note.octave === 2 ? "#4CAF50" :
                                               note.octave === 3 ? "#FFC107" :
                                               note.octave === 4 ? "#F44336" : "#9C27B0"

                                    ctx.fillStyle = color
                                    ctx.globalAlpha = Math.min(1.0, note.amplitude / 100.0)
                                    ctx.fillRect(x, y - 1, sliceWidth, 3)
                                }
                            }

                            ctx.globalAlpha = 1.0
                        }
                    }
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
