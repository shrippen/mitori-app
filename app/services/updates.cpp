#include "updates.h"

#include <QCoreApplication>
#include <QDateTime>
#include <QDir>
#include <QJsonDocument>
#include <QJsonObject>
#include <QSettings>
#include <QStandardPaths>
#include <QVersionNumber>

namespace {

// Format: shrippen.github.io/overview/VERSIONS.md.
const QUrl kVersions(QStringLiteral("https://shrippen.github.io/versions.json"));
constexpr auto kSourceEnv = "MITORI_VERSIONS";      // another source (tests: a local file)
constexpr int kFormat = 1;
const QString kProject = QStringLiteral("mitori");
constexpr auto kEnabledKey = "updates/enabled";
constexpr auto kAskedKey = "updates/asked";          // the last request, whatever came of it
constexpr auto kDismissedKey = "updates/dismissed";
constexpr qint64 kDaySeconds = 24 * 60 * 60;
constexpr int kAgainMs = 60 * 60 * 1000;            // an app left open looks whether a day is over

QUrl source()
{
    return qEnvironmentVariableIsSet(kSourceEnv) ? QUrl(qEnvironmentVariable(kSourceEnv)) : kVersions;
}

// Missing parts count as 0.
QVersionNumber number(const QString &version)
{
    return QVersionNumber::fromString(version).normalized();
}

QString cacheFile()
{
    return QDir(QStandardPaths::writableLocation(QStandardPaths::CacheLocation)).filePath(QStringLiteral("versions.json"));
}

} // namespace

Updates::Updates(QObject *parent)
    : Updates(source(), cacheFile(), QCoreApplication::applicationVersion(), parent)
{
}

Updates::Updates(const QUrl &source, const QString &file, const QString &version, QObject *parent)
    : QObject(parent)
    , m_version(version)
    , m_download(source, file, kDaySeconds, [this](const QByteArray &data) { return take(data); })
{
    m_again.setInterval(kAgainMs);
    connect(&m_again, &QTimer::timeout, this, &Updates::check);
    connect(&m_download, &StoredDownload::changed, this, &Updates::changed);
    m_download.readFile();
}

bool Updates::supported() const
{
#ifdef MITORI_UPDATE_CHECK
    return true;
#else
    return false;
#endif
}

bool Updates::enabled() const
{
    return supported() && QSettings().value(QLatin1String(kEnabledKey), true).toBool();
}

void Updates::setEnabled(bool on)
{
    if (on == enabled()) {
        return;
    }
    QSettings().setValue(QLatin1String(kEnabledKey), on);
    emit changed();
    check();
}

bool Updates::available() const
{
    return enabled() && number(m_latest) > number(m_version)
           && QSettings().value(QLatin1String(kDismissedKey)).toString() != m_latest;
}

void Updates::check()
{
    if (!enabled()) {
        m_again.stop();
        return;
    }
    m_again.start();

    // A failure waits for tomorrow too: the promise is one request a day.
    const QDateTime now = QDateTime::currentDateTimeUtc();
    const QDateTime asked = QSettings().value(QLatin1String(kAskedKey)).toDateTime();
    if (asked.isValid() && asked <= now && asked.secsTo(now) < kDaySeconds) {
        return;
    }
    QSettings().setValue(QLatin1String(kAskedKey), now);
    m_download.reload(StoredDownload::Reload::Always);
}

void Updates::dismiss()
{
    QSettings().setValue(QLatin1String(kDismissedKey), m_latest);
    emit changed();
}

// Only a https link is opened; anything unexpected is no answer.
bool Updates::take(const QByteArray &data)
{
    const QJsonObject root = QJsonDocument::fromJson(data).object();
    const QJsonObject mitori = root.value(QStringLiteral("projects")).toObject().value(kProject).toObject();
    const QString version = mitori.value(QStringLiteral("version")).toString();
    const QUrl url(mitori.value(QStringLiteral("url")).toString());
    if (root.value(QStringLiteral("format")).toInt() != kFormat || version.isEmpty() || url.scheme() != QLatin1String("https")) {
        return false;
    }
    m_latest = version;
    m_url = url;
    return true;
}
