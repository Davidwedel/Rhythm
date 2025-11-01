#ifndef SHAKEDETECTOR_H
#define SHAKEDETECTOR_H

#include <QObject>
#include <QAccelerometer>
#include <QAccelerometerReading>
#include <QTimer>
#include <QVector>
#include <QDateTime>

class ShakeDetector : public QObject
{
    Q_OBJECT
    Q_PROPERTY(int bpm READ bpm NOTIFY bpmChanged)
    Q_PROPERTY(double beatSensitivity READ beatSensitivity WRITE setBeatSensitivity NOTIFY beatSensitivityChanged)

public:
    explicit ShakeDetector(QObject *parent = nullptr);
    ~ShakeDetector();

    int bpm() const { return m_bpm; }
    double beatSensitivity() const { return m_beatSensitivity; }

    void setBeatSensitivity(double sensitivity);

    Q_INVOKABLE void start();
    Q_INVOKABLE void stop();

signals:
    void bpmChanged();
    void shakeDetected();
    void beatSensitivityChanged();

private slots:
    void handleReading();
    void calculateBPM();

private:
    QAccelerometer *m_accelerometer;
    QTimer *m_bpmCalculationTimer;

    QVector<qint64> m_shakeTimes;
    qint64 m_lastShakeTime;

    int m_bpm;
    double m_beatSensitivity;  // 0-5 slider value (inverted internally)
    double m_shakeThreshold;   // Actual threshold used

    static constexpr int SHAKE_COOLDOWN_MS = 300;    // Hardcoded cooldown
    static constexpr int MAX_SHAKE_HISTORY = 10;     // Number of shakes to keep for BPM calculation
    static constexpr int BPM_CALC_INTERVAL_MS = 500; // How often to recalculate BPM

    double calculateMagnitude(const QAccelerometerReading *reading);
    void updateThreshold();
    void loadSettings();
    void saveSettings();
};

#endif // SHAKEDETECTOR_H
