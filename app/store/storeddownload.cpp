#include "storeddownload.h"

#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QNetworkAccessManager>
#include <QNetworkReply>
#include <QNetworkRequest>
#include <QSaveFile>
#include <QTimeZone>

namespace {
constexpr int kTimeoutMs = 30 * 1000;       // without a byte for this long the load fails
}

StoredDownload::StoredDownload(const QUrl &source, const QString &file, qint64 freshSeconds, Take take, QObject *parent)
    : QObject(parent)
    , m_source(source)
    , m_file(file)
    , m_freshSeconds(freshSeconds)
    , m_take(std::move(take))
{
}

void StoredDownload::readFile()
{
    QFile file(m_file);
    if (!file.open(QIODevice::ReadOnly) || !m_take(file.readAll())) {
        return;
    }
    m_loaded = QFileInfo(file).lastModified(QTimeZone::UTC);
    m_state = State::Ready;
}

void StoredDownload::reload(Reload when)
{
    if (m_state == State::Loading) {
        return;
    }
    if (when == Reload::Older && m_loaded.isValid() && m_loaded.secsTo(QDateTime::currentDateTimeUtc()) < m_freshSeconds) {
        return;
    }

    if (!m_network) {
        m_network = new QNetworkAccessManager(this);
        connect(m_network, &QNetworkAccessManager::finished, this, &StoredDownload::received);
    }
    QNetworkRequest request(m_source);
    request.setTransferTimeout(kTimeoutMs);
    m_network->get(request);
    setState(State::Loading);
}

void StoredDownload::received(QNetworkReply *reply)
{
    reply->deleteLater();
    const QByteArray data = reply->error() == QNetworkReply::NoError ? reply->readAll() : QByteArray();
    if (!m_take(data)) {
        qWarning("%s could not be loaded: %s", qPrintable(m_source.toDisplayString()), qPrintable(reply->errorString()));
        setState(State::Failed);
        return;
    }

    QDir().mkpath(QFileInfo(m_file).absolutePath());
    QSaveFile file(m_file);
    if (file.open(QIODevice::WriteOnly)) {
        file.write(data);
        file.commit();
    }
    m_loaded = QDateTime::currentDateTimeUtc();
    setState(State::Ready);
}

void StoredDownload::setState(State state)
{
    m_state = state;
    emit changed();
}
