#include "audioleveldetector.h"
#include <QAudioFormat>
#include <QMediaDevices>
#include <QtMath>
#include <QDebug>

AudioLevelDetector::AudioLevelDetector(QObject *parent)
    : QObject(parent)
    , m_audioSource(nullptr)
    , m_inputDevice(nullptr)
    , m_processTimer(new QTimer(this))
    , m_decibels(0.0)
    , m_level(0.0)
{
    QAudioFormat format;
    format.setSampleRate(44100);
    format.setChannelCount(1);
    format.setSampleFormat(QAudioFormat::Int16);

    QAudioDevice inputDevice = QMediaDevices::defaultAudioInput();

    m_audioSource = new QAudioSource(inputDevice, format, this);

    m_processTimer->setInterval(50);
    connect(m_processTimer, &QTimer::timeout, this, &AudioLevelDetector::processAudio);

    qDebug() << "AudioLevelDetector created (not started)";
}

AudioLevelDetector::~AudioLevelDetector()
{
    stop();
}

void AudioLevelDetector::start()
{
    if (m_inputDevice)
        return;

    m_inputDevice = m_audioSource->start();
    m_processTimer->start();
    qDebug() << "AudioLevelDetector started";
}

void AudioLevelDetector::stop()
{
    if (!m_inputDevice)
        return;

    m_audioSource->stop();
    m_processTimer->stop();
    m_inputDevice = nullptr;
    m_decibels = 0.0;
    m_level = 0.0;
    qDebug() << "AudioLevelDetector stopped";
}

void AudioLevelDetector::processAudio()
{
    if (!m_inputDevice)
        return;

    QByteArray audioData = m_inputDevice->readAll();
    if (audioData.isEmpty())
        return;

    double rms = calculateRMS(audioData);
    double newLevel = qBound(0.0, rms / 32768.0, 1.0);
    double newDecibels = rmsToDecibels(rms);

    if (!qFuzzyCompare(m_level, newLevel)) {
        m_level = newLevel;
        emit levelChanged();
    }

    if (!qFuzzyCompare(m_decibels, newDecibels)) {
        m_decibels = newDecibels;
        emit decibelsChanged();
    }
}

double AudioLevelDetector::calculateRMS(const QByteArray &data)
{
    const qint16 *samples = reinterpret_cast<const qint16*>(data.constData());
    int sampleCount = data.size() / sizeof(qint16);

    if (sampleCount == 0)
        return 0.0;

    qint64 sum = 0;
    for (int i = 0; i < sampleCount; ++i) {
        qint64 sample = samples[i];
        sum += sample * sample;
    }

    return qSqrt(static_cast<double>(sum) / sampleCount);
}

double AudioLevelDetector::rmsToDecibels(double rms)
{
    if (rms < 1.0)
        return 0.0;

    double db = 20.0 * log10(rms / 32768.0);
    return qMax(0.0, db + 100.0);
}
