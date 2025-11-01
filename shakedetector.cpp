#include "shakedetector.h"
#include <QtMath>
#include <QDebug>
#include <QSettings>
#include <algorithm>

ShakeDetector::ShakeDetector(QObject *parent)
    : QObject(parent)
    , m_accelerometer(new QAccelerometer(this))
    , m_bpmCalculationTimer(new QTimer(this))
    , m_lastShakeTime(0)
    , m_bpm(0)
    , m_beatSensitivity(2.5)
    , m_shakeThreshold(2.5)
{
    m_accelerometer->setAccelerationMode(QAccelerometer::Combined);
    connect(m_accelerometer, &QAccelerometer::readingChanged, this, &ShakeDetector::handleReading);

    m_bpmCalculationTimer->setInterval(BPM_CALC_INTERVAL_MS);
    connect(m_bpmCalculationTimer, &QTimer::timeout, this, &ShakeDetector::calculateBPM);

    loadSettings();

    qDebug() << "ShakeDetector created (not started)";
}

ShakeDetector::~ShakeDetector()
{
    saveSettings();
    stop();
}

void ShakeDetector::start()
{
    if (m_accelerometer->isActive())
        return;

    m_accelerometer->start();
    m_bpmCalculationTimer->start();
    qDebug() << "ShakeDetector started";
}

void ShakeDetector::stop()
{
    if (!m_accelerometer->isActive())
        return;

    m_accelerometer->stop();
    m_bpmCalculationTimer->stop();
    m_shakeTimes.clear();
    if (m_bpm != 0) {
        m_bpm = 0;
        emit bpmChanged();
    }
    qDebug() << "ShakeDetector stopped";
}

void ShakeDetector::setBeatSensitivity(double sensitivity)
{
    if (qFuzzyCompare(m_beatSensitivity, sensitivity))
        return;

    m_beatSensitivity = sensitivity;
    updateThreshold();
    saveSettings();
    emit beatSensitivityChanged();
    qDebug() << "Sensitivity:" << sensitivity << "threshold:" << m_shakeThreshold;
}

void ShakeDetector::updateThreshold()
{
    m_shakeThreshold = 5.0 - m_beatSensitivity;
    qDebug() << "Threshold:" << m_shakeThreshold;
}

void ShakeDetector::loadSettings()
{
    QSettings settings("RhythmBPM", "ShakeDetector");
    m_beatSensitivity = settings.value("beatSensitivity", 2.5).toDouble();
    updateThreshold();
    qDebug() << "Loaded sensitivity:" << m_beatSensitivity;
}

void ShakeDetector::saveSettings()
{
    QSettings settings("RhythmBPM", "ShakeDetector");
    settings.setValue("beatSensitivity", m_beatSensitivity);
    settings.sync();
}

void ShakeDetector::handleReading()
{
    QAccelerometerReading *reading = m_accelerometer->reading();
    if (!reading)
        return;

    double magnitude = calculateMagnitude(reading);
    qint64 currentTime = QDateTime::currentMSecsSinceEpoch();

    // Check if shake threshold exceeded and cooldown period has passed
    if (magnitude > m_shakeThreshold && (currentTime - m_lastShakeTime) > SHAKE_COOLDOWN_MS) {
        m_lastShakeTime = currentTime;
        m_shakeTimes.append(currentTime);

        // Keep only recent shakes
        while (m_shakeTimes.size() > MAX_SHAKE_HISTORY) {
            m_shakeTimes.removeFirst();
        }

        emit shakeDetected();
        qDebug() << "Shake detected! Magnitude:" << magnitude << "BPM:" << m_bpm;
    }
}

void ShakeDetector::calculateBPM()
{
    qint64 currentTime = QDateTime::currentMSecsSinceEpoch();

    // Reset to 0 if no shakes for 3 seconds
    if (!m_shakeTimes.isEmpty() && (currentTime - m_shakeTimes.last()) > 3000) {
        m_shakeTimes.clear();
        if (m_bpm != 0) {
            m_bpm = 0;
            emit bpmChanged();
        }
        return;
    }

    if (m_shakeTimes.size() < 2) {
        if (m_bpm != 0) {
            m_bpm = 0;
            emit bpmChanged();
        }
        return;
    }

    // Remove shakes older than 10 seconds
    while (!m_shakeTimes.isEmpty() && (currentTime - m_shakeTimes.first()) > 10000) {
        m_shakeTimes.removeFirst();
    }

    if (m_shakeTimes.size() < 2) {
        if (m_bpm != 0) {
            m_bpm = 0;
            emit bpmChanged();
        }
        return;
    }

    // Calculate intervals between consecutive shakes
    QVector<qint64> intervals;
    for (int i = 1; i < m_shakeTimes.size(); ++i) {
        intervals.append(m_shakeTimes[i] - m_shakeTimes[i - 1]);
    }

    // Calculate median interval
    std::sort(intervals.begin(), intervals.end());
    double medianIntervalMs;
    int size = intervals.size();
    if (size % 2 == 0) {
        medianIntervalMs = (intervals[size / 2 - 1] + intervals[size / 2]) / 2.0;
    } else {
        medianIntervalMs = intervals[size / 2];
    }

    double medianIntervalMin = medianIntervalMs / 60000.0;

    int newBpm = qRound(1.0 / medianIntervalMin);

    // Sanity check: BPM should be between 30 and 300
    if (newBpm < 30 || newBpm > 300) {
        newBpm = 0;
    }

    if (newBpm != m_bpm) {
        m_bpm = newBpm;
        emit bpmChanged();
    }
}

double ShakeDetector::calculateMagnitude(const QAccelerometerReading *reading)
{
    double x = reading->x();
    double y = reading->y();
    double z = reading->z();

    // Remove gravity component (approximately 9.8 m/s^2)
    // We're looking for sudden accelerations, not constant gravity
    static double lastX = x;
    static double lastY = y;
    static double lastZ = z;

    double deltaX = x - lastX;
    double deltaY = y - lastY;
    double deltaZ = z - lastZ;

    lastX = x;
    lastY = y;
    lastZ = z;

    return qSqrt(deltaX * deltaX + deltaY * deltaY + deltaZ * deltaZ);
}
