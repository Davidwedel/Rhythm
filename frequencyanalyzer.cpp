#include "frequencyanalyzer.h"
#include <QAudioFormat>
#include <QMediaDevices>
#include <QtMath>
#include <QDebug>
#include <QSettings>
#include <QVariantMap>

FrequencyAnalyzer::FrequencyAnalyzer(QObject *parent)
    : QObject(parent)
    , m_audioSource(nullptr)
    , m_inputDevice(nullptr)
    , m_processTimer(new QTimer(this))
    , m_rootNote("C")
    , m_sensitivity(5.0)
{
    loadSettings();

    QAudioFormat format;
    format.setSampleRate(SAMPLE_RATE);
    format.setChannelCount(1);
    format.setSampleFormat(QAudioFormat::Int16);

    QAudioDevice inputDevice = QMediaDevices::defaultAudioInput();

    m_audioSource = new QAudioSource(inputDevice, format, this);

    m_processTimer->setInterval(200);  // Slower updates for better performance
    connect(m_processTimer, &QTimer::timeout, this, &FrequencyAnalyzer::processAudio);

    qDebug() << "FrequencyAnalyzer created (not started)";
}

FrequencyAnalyzer::~FrequencyAnalyzer()
{
    saveSettings();
    stop();
}

void FrequencyAnalyzer::start()
{
    if (m_inputDevice)
        return;

    m_inputDevice = m_audioSource->start();
    m_processTimer->start();
    qDebug() << "FrequencyAnalyzer started";
}

void FrequencyAnalyzer::stop()
{
    if (!m_inputDevice)
        return;

    m_audioSource->stop();
    m_processTimer->stop();
    m_inputDevice = nullptr;
    m_detectedNotes.clear();
    emit detectedNotesChanged();
    qDebug() << "FrequencyAnalyzer stopped";
}

void FrequencyAnalyzer::setRootNote(const QString &note)
{
    if (m_rootNote == note)
        return;

    m_rootNote = note;
    saveSettings();
    emit rootNoteChanged();
    qDebug() << "Root note changed to:" << note;
}

void FrequencyAnalyzer::setSensitivity(double sensitivity)
{
    if (qFuzzyCompare(m_sensitivity, sensitivity))
        return;

    m_sensitivity = sensitivity;
    saveSettings();
    emit sensitivityChanged();
    qDebug() << "Sensitivity changed to:" << sensitivity;
}

void FrequencyAnalyzer::processAudio()
{
    if (!m_inputDevice)
        return;

    QByteArray audioData = m_inputDevice->readAll();
    if (audioData.size() < SAMPLE_SIZE * 2)
        return;

    // Convert bytes to float samples
    const qint16 *samples = reinterpret_cast<const qint16*>(audioData.constData());
    int sampleCount = qMin(audioData.size() / 2, SAMPLE_SIZE);

    QVector<float> floatSamples(sampleCount);
    for (int i = 0; i < sampleCount; ++i) {
        floatSamples[i] = samples[i] / 32768.0f;
    }

    // Apply Hanning window to reduce spectral leakage
    applyHanningWindow(floatSamples);

    // Perform FFT with zero padding
    QVector<float> magnitudes(FFT_SIZE / 2);
    performFFT(floatSamples, magnitudes);

    // Detect frequency peaks
    detectPeaks(magnitudes);
}

void FrequencyAnalyzer::applyHanningWindow(QVector<float> &samples)
{
    // Apply Hanning window to reduce spectral leakage
    int N = samples.size();
    for (int n = 0; n < N; ++n) {
        float window = 0.5f * (1.0f - qCos(2.0f * M_PI * n / (N - 1)));
        samples[n] *= window;
    }
}

void FrequencyAnalyzer::performFFT(const QVector<float> &samples, QVector<float> &magnitudes)
{
    // Zero-pad to FFT_SIZE for better frequency resolution
    QVector<float> paddedSamples(FFT_SIZE, 0.0f);
    for (int i = 0; i < samples.size(); ++i) {
        paddedSamples[i] = samples[i];
    }

    // Calculate frequency resolution
    float freqResolution = (float)SAMPLE_RATE / FFT_SIZE;
    int minBin = qMax(1, (int)(50.0f / freqResolution));
    int maxBin = qMin(magnitudes.size() - 1, (int)(4000.0f / freqResolution));

    magnitudes.fill(0.0f);

    // DFT for musical frequency range only - skip every other bin for speed
    for (int k = minBin; k <= maxBin; k += 2) {
        float real = 0.0f;
        float imag = 0.0f;

        for (int n = 0; n < SAMPLE_SIZE; ++n) {  // Only use actual samples, not padding
            float angle = 2.0f * M_PI * k * n / FFT_SIZE;
            real += paddedSamples[n] * qCos(angle);
            imag -= paddedSamples[n] * qSin(angle);
        }

        magnitudes[k] = qSqrt(real * real + imag * imag);
    }
}

void FrequencyAnalyzer::detectPeaks(const QVector<float> &magnitudes)
{
    QVariantList notes;

    // Frequency resolution (improved with zero padding)
    float freqResolution = (float)SAMPLE_RATE / FFT_SIZE;

    // Find global maximum for relative threshold
    float maxMagnitude = 0.0f;
    for (int i = 10; i < magnitudes.size() - 10; ++i) {
        if (magnitudes[i] > maxMagnitude) {
            maxMagnitude = magnitudes[i];
        }
    }

    // Better threshold with sensitivity control
    // Higher sensitivity = lower threshold
    float relativeThreshold = (11.0f - m_sensitivity) / 50.0f; // 0.2 to 0.02
    float threshold = maxMagnitude * relativeThreshold;

    // Higher minimum threshold to reduce noise/flashing
    float minThreshold = 0.5f;
    threshold = qMax(threshold, minThreshold);

    // Find peaks in spectrum
    for (int i = 10; i < magnitudes.size() - 10; ++i) {
        float magnitude = magnitudes[i];

        if (magnitude < threshold)
            continue;

        // Check if it's a local peak (like np.argmax in a window)
        bool isPeak = true;
        for (int j = -3; j <= 3; ++j) {
            if (j != 0 && magnitudes[i + j] >= magnitude) {
                isPeak = false;
                break;
            }
        }

        if (isPeak) {
            // Quadratic interpolation for sub-bin accuracy (like the repo)
            float alpha = magnitudes[i - 1];
            float beta = magnitudes[i];
            float gamma = magnitudes[i + 1];

            float p = 0.5f * (alpha - gamma) / (alpha - 2.0f * beta + gamma);
            float interpolatedBin = i + p;

            float frequency = interpolatedBin * freqResolution;

            // Only consider musical range (50 Hz to 4000 Hz)
            if (frequency < 50.0f || frequency > 4000.0f)
                continue;

            int octave;
            QString solfege;
            QString noteName = frequencyToNote(frequency, octave, solfege);

            QVariantMap noteData;
            noteData["note"] = noteName;
            noteData["solfege"] = solfege;
            noteData["octave"] = octave;
            noteData["frequency"] = frequency;
            noteData["amplitude"] = qMin(100.0f, (magnitude / maxMagnitude) * 100.0f);

            notes.append(noteData);
        }
    }

    if (notes != m_detectedNotes) {
        m_detectedNotes = notes;
        emit detectedNotesChanged();
    }
}

QString FrequencyAnalyzer::frequencyToNote(float frequency, int &octave, QString &solfege)
{
    // A4 = 440 Hz, MIDI note 69
    float midiNote = 12.0f * log2f(frequency / 440.0f) + 69.0f;
    int noteIndex = qRound(midiNote);

    octave = (noteIndex / 12) - 1;
    int chromaticIndex = noteIndex % 12;

    static const QStringList chromaticNotes = {
        "C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"
    };

    QString noteName = chromaticNotes[chromaticIndex];

    // Convert to solfège based on root note
    int rootOffset = noteToSolfegeOffset(m_rootNote);
    int solfegeIndex = (chromaticIndex - rootOffset + 12) % 12;

    static const QStringList solfegeNotes = {
        "Do", "Di", "Re", "Ri", "Mi", "Fa", "Fi", "So", "Si", "La", "Li", "Ti"
    };

    solfege = solfegeNotes[solfegeIndex];

    return noteName;
}

int FrequencyAnalyzer::noteToSolfegeOffset(const QString &note)
{
    static const QMap<QString, int> noteOffsets = {
        {"C", 0}, {"C#", 1}, {"D", 2}, {"D#", 3},
        {"E", 4}, {"F", 5}, {"F#", 6}, {"G", 7},
        {"G#", 8}, {"A", 9}, {"A#", 10}, {"B", 11}
    };

    return noteOffsets.value(note, 0);
}

void FrequencyAnalyzer::loadSettings()
{
    QSettings settings("RhythmBPM", "FrequencyAnalyzer");
    m_rootNote = settings.value("rootNote", "C").toString();
    m_sensitivity = settings.value("sensitivity", 5.0).toDouble();
    qDebug() << "Loaded root note:" << m_rootNote << "sensitivity:" << m_sensitivity;
}

void FrequencyAnalyzer::saveSettings()
{
    QSettings settings("RhythmBPM", "FrequencyAnalyzer");
    settings.setValue("rootNote", m_rootNote);
    settings.setValue("sensitivity", m_sensitivity);
    settings.sync();
}
