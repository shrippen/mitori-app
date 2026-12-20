#include "codescanner.h"

#include <QDateTime>
#include <QFutureWatcher>
#include <QtConcurrent>

#include "bundlecrypto.h"
#include "permission.h"
#include "qrreader.h"

namespace {

constexpr qint64 kReadGapMs = 100;      // a camera sends 30 frames a second; the battery needs not all

// What stands in for the device in a test build; nothing in one that ships.
QByteArray standIn()
{
#ifdef MITORI_TEST_CAMERA
    return qgetenv("MITORI_CAMERA");
#else
    return {};
#endif
}

} // namespace

CodeScanner::CodeScanner(QObject *parent)
    : QObject(parent)
{
}

bool CodeScanner::liveCamera() const
{
    return standIn().isEmpty();
}

void CodeScanner::open()
{
    if (m_asking) {
        return;
    }

    const QByteArray stand = standIn();
    if (stand == "frames") {
        emit ready();
        return;
    }
    if (stand == "denied") {
        emit refused();
        return;
    }

    // Android: a dialog the first time, a refusal at once when the user said never. Not Qt's own
    // question: beside an accessibility service (KDE Connect) Qt shows none and says "denied".
    m_asking = true;
    PhoneCamera::ask(this, QCameraPermission{}, [this](bool granted) {
        m_asking = false;
        if (granted) {
            emit ready();
        } else {
            emit refused();
        }
    });
}

void CodeScanner::watch(QVideoSink *sink)
{
    stop();
    m_sink = sink;
    if (sink) {
        // The camera's thread may send them: queued to this one, read on a worker.
        connect(sink, &QVideoSink::videoFrameChanged, this, &CodeScanner::take);
    }
}

void CodeScanner::unwatch(QVideoSink *sink)
{
    if (sink == m_sink) {
        stop();
    }
}

void CodeScanner::stop()
{
    if (m_sink) {
        disconnect(m_sink, nullptr, this, nullptr);
    }
    m_sink = nullptr;
    ++m_watch;
}

void CodeScanner::take(const QVideoFrame &frame)
{
    const qint64 now = QDateTime::currentMSecsSinceEpoch();
    if (m_reading || !m_sink || now - m_lastRead < kReadGapMs) {
        return;
    }
    m_reading = true;
    m_lastRead = now;

    const int watching = m_watch;
    auto *reading = new QFutureWatcher<QString>(this);
    connect(reading, &QFutureWatcher<QString>::finished, this, [this, reading, watching] {
        m_reading = false;
        const QString text = reading->result();
        reading->deleteLater();
        if (watching == m_watch && !text.isEmpty()) {
            report(text);
        }
    });
    reading->setFuture(QtConcurrent::run([frame] { return QrReader::read(frame); }));
}

void CodeScanner::report(const QString &text)
{
    const QString code = BundleCrypto::normalized(text);
    if (code.isEmpty()) {
        emit foreign();
        return;
    }
    stop();
    emit found(BundleCrypto::grouped(code));
}
