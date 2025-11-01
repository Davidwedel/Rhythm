#ifndef FREQUENCYANALYZER_H
#define FREQUENCYANALYZER_H

#include <QObject>
#include <QAudioSource>
#include <QAudioDevice>
#include <QIODevice>
#include <QTimer>
#include <QVector>
#include <QVariantList>

class FrequencyAnalyzer : public QObject
{
    Q_OBJECT
    Q_PROPERTY(QString rootNote READ rootNote WRITE setRootNote NOTIFY rootNoteChanged)
    Q_PROPERTY(QVariantList detectedNotes READ detectedNotes NOTIFY detectedNotesChanged)
    Q_PROPERTY(double sensitivity READ sensitivity WRITE setSensitivity NOTIFY sensitivityChanged)

public:
    explicit FrequencyAnalyzer(QObject *parent = nullptr);
    ~FrequencyAnalyzer();

    QString rootNote() const { return m_rootNote; }
    void setRootNote(const QString &note);
    QVariantList detectedNotes() const { return m_detectedNotes; }
    double sensitivity() const { return m_sensitivity; }
    void setSensitivity(double sensitivity);

    Q_INVOKABLE void start();
    Q_INVOKABLE void stop();

signals:
    void rootNoteChanged();
    void detectedNotesChanged();
    void sensitivityChanged();

private slots:
    void processAudio();

private:
    QAudioSource *m_audioSource;
    QIODevice *m_inputDevice;
    QTimer *m_processTimer;

    QString m_rootNote;
    QVariantList m_detectedNotes;
    double m_sensitivity;

    QVector<float> m_audioBuffer;
    static constexpr int SAMPLE_SIZE = 1024;  // Reduced for performance
    static constexpr int FFT_SIZE = 2048; // Fixed size for speed
    static constexpr int SAMPLE_RATE = 44100;

    void applyHanningWindow(QVector<float> &samples);
    void performFFT(const QVector<float> &samples, QVector<float> &magnitudes);
    void detectPeaks(const QVector<float> &magnitudes);
    QString frequencyToNote(float frequency, int &octave, QString &solfege);
    int noteToSolfegeOffset(const QString &note);
    void loadSettings();
    void saveSettings();
};

#endif // FREQUENCYANALYZER_H
