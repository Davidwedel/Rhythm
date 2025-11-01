#ifndef AUDIOLEVELDETECTOR_H
#define AUDIOLEVELDETECTOR_H

#include <QObject>
#include <QAudioSource>
#include <QAudioDevice>
#include <QIODevice>
#include <QTimer>

class AudioLevelDetector : public QObject
{
    Q_OBJECT
    Q_PROPERTY(double decibels READ decibels NOTIFY decibelsChanged)
    Q_PROPERTY(double level READ level NOTIFY levelChanged)

public:
    explicit AudioLevelDetector(QObject *parent = nullptr);
    ~AudioLevelDetector();

    double decibels() const { return m_decibels; }
    double level() const { return m_level; }

    Q_INVOKABLE void start();
    Q_INVOKABLE void stop();

signals:
    void decibelsChanged();
    void levelChanged();

private slots:
    void processAudio();

private:
    QAudioSource *m_audioSource;
    QIODevice *m_inputDevice;
    QTimer *m_processTimer;

    double m_decibels;
    double m_level;

    double calculateRMS(const QByteArray &data);
    double rmsToDecibels(double rms);
};

#endif // AUDIOLEVELDETECTOR_H
