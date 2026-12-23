#include "bundles.h"

#include "catalog.h"
#include "diskspace.h"

#include <QCoreApplication>
#include <QDir>
#include <QFileInfo>
#include <QFutureWatcher>
#include <QJsonArray>
#include <QJsonDocument>
#include <QNetworkAccessManager>
#include <QNetworkInformation>
#include <QSettings>
#include <QtConcurrent/QtConcurrentRun>

namespace {

// The public manifest (tools/bundle.py hochladen): which bundles exist, their files, the codes'
// entries. It holds no code and no key.
const QUrl kManifest(QStringLiteral("https://git.arianw.de/api/packages/shrippen/generic/mitori-manifest/1/manifest.json"));
constexpr int kFormat = 2;                      // "format" of the manifest
constexpr auto kWifiEnv = "MITORI_WIFI";
constexpr auto kWifiOnlyKey = "videos/wifiOnly";
constexpr qint64 kFreshSeconds = 6 * 60 * 60;
const QString kManifestFile = QStringLiteral("manifest.json");
const QString kContentKey = QStringLiteral("inhalt");
const QString kSubtitleKey = QStringLiteral("untertitel");      // in the manifest's video, and the mark of a queued track
const QString kVideoFileKey = QStringLiteral("videoDatei");     // a queued track's video file (its name is the track's)
const QString kContentFile = QStringLiteral("inhalt.json");     // the decrypted content, while loading

// MITORI_BUNDLES_MANIFEST: another manifest (tests: a local file).
QUrl manifestSource()
{
    return qEnvironmentVariableIsSet("MITORI_BUNDLES_MANIFEST") ? QUrl(qEnvironmentVariable("MITORI_BUNDLES_MANIFEST")) : kManifest;
}

QString manifestFile(const BundleShelf &shelf)
{
    return QDir(shelf.root()).filePath(kManifestFile);
}

} // namespace

Bundles::Bundles(QObject *parent)
    : QObject(parent)
    , m_shelf(&BundleShelf::shared())
    , m_download(manifestSource(), manifestFile(*m_shelf), kFreshSeconds, [this](const QByteArray &data) { return takeManifest(data); })
    , m_language(Catalog::language())
{
    watchLanguage();
    watchNetwork();
    loadCache();
    // The videos moved (Storage): their size and the free space are another disk's.
    connect(&BundleShelf::notifier(), &BundleShelfNotifier::changed, this, &Bundles::changed);
    // A move may end after Wi-Fi came: load() returned silently then, the bundle still waits.
    connect(&BundleShelf::notifier(), &BundleShelfNotifier::changed, this, &Bundles::networkChanged);
}

Bundles::Bundles(const QUrl &manifest, const QString &root, QObject *parent)
    : QObject(parent)
    , m_ownShelf(std::make_unique<BundleShelf>(root))
    , m_shelf(m_ownShelf.get())
    , m_download(manifest, manifestFile(*m_shelf), kFreshSeconds, [this](const QByteArray &data) { return takeManifest(data); })
    , m_language(Catalog::language())
{
    watchLanguage();
    watchNetwork();
    loadCache();
}

Bundles::Bundles(const QUrl &manifest, BundleShelf &shelf, QObject *parent)
    : QObject(parent)
    , m_shelf(&shelf)
    , m_download(manifest, manifestFile(*m_shelf), kFreshSeconds, [this](const QByteArray &data) { return takeManifest(data); })
    , m_language(Catalog::language())
{
    watchLanguage();
    watchNetwork();
    loadCache();
    connect(&BundleShelf::notifier(), &BundleShelfNotifier::changed, this, &Bundles::networkChanged);
}

// A new catalog (Appearance::setLanguage) may bring the titles' other language.
void Bundles::watchLanguage()
{
    if (auto *app = QCoreApplication::instance()) {
        app->installEventFilter(this);
    }
}

// Wi-Fi or a cable may come after a bundle began to wait for it (State::Waiting).
void Bundles::watchNetwork()
{
    if (!QNetworkInformation::instance()
        && !QNetworkInformation::loadBackendByFeatures(QNetworkInformation::Feature::TransportMedium)) {
        return;
    }
    const QNetworkInformation *info = QNetworkInformation::instance();
    connect(info, &QNetworkInformation::transportMediumChanged, this, &Bundles::networkChanged);
    connect(info, &QNetworkInformation::isMeteredChanged, this, &Bundles::networkChanged);
}

void Bundles::networkChanged()
{
    if (!onWifi() || m_shelf->moving()) {
        return;
    }
    const auto ids = m_failed.keys();
    for (const QString &id : ids) {
        if (m_failed.value(id) == State::Waiting) {
            load(id);
        }
    }
}

bool Bundles::eventFilter(QObject *watched, QEvent *event)
{
    if (event->type() == QEvent::LanguageChange && watched == QCoreApplication::instance()
        && m_language != Catalog::language()) {
        m_language = Catalog::language();
        emit changed();
    }
    return QObject::eventFilter(watched, event);
}

Bundles::~Bundles()
{
    // Before the network they use.
    qDeleteAll(m_loads);
}

QNetworkAccessManager *Bundles::network()
{
    if (!m_network) {
        m_network = new QNetworkAccessManager(this);
    }
    return m_network;
}

bool Bundles::wifiOnly() const
{
    return QSettings().value(QLatin1String(kWifiOnlyKey), true).toBool();
}

void Bundles::setWifiOnly(bool on)
{
    if (on == wifiOnly()) {
        return;
    }
    QSettings().setValue(QLatin1String(kWifiOnlyKey), on);
    emit changed();
}

// MITORI_WIFI=0|1: no network information, the answer is given (tests).
bool Bundles::onWifi()
{
    if (qEnvironmentVariableIsSet(kWifiEnv)) {
        return qEnvironmentVariableIntValue(kWifiEnv) != 0;
    }
    if (!QNetworkInformation::instance()
        && !QNetworkInformation::loadBackendByFeatures(QNetworkInformation::Feature::TransportMedium)) {
        return true;    // unknown: no way to tell, as on most desktops
    }
    const QNetworkInformation *info = QNetworkInformation::instance();
    if (info->supports(QNetworkInformation::Feature::Metered) && info->isMetered()) {
        return false;
    }
    switch (info->transportMedium()) {
    case QNetworkInformation::TransportMedium::Cellular:
        return false;
    default:
        return true;
    }
}

// The manifest as last loaded: the list and the codes' entries also offline.
void Bundles::loadCache()
{
    // Only the shelf's own bundles: the videos' place may be a folder the user picked, with other
    // folders whose names merely look like an update's or a download's leftovers.
    const auto bundles = m_shelf->bundles();
    for (auto it = bundles.cbegin(); it != bundles.cend(); ++it) {
        BundleLoad::repair(*m_shelf, it.key());
    }
    connect(&m_download, &StoredDownload::changed, this, &Bundles::changed);
    m_download.readFile();
}

void Bundles::reload(Reload when)
{
    m_download.reload(StoredDownload::Reload(when));
}

// Another format or no JSON (an error page) does not replace the manifest on the device.
bool Bundles::takeManifest(const QByteArray &data)
{
    const QJsonObject m = QJsonDocument::fromJson(data).object();
    if (m.value(QStringLiteral("format")).toInt() != kFormat) {
        return false;
    }
    m_manifest = m;
    return true;
}

// Only bundles whose id can name a folder (BundleShelf::validId): the id goes into paths.
QJsonObject Bundles::manifestBundle(const QString &id, Kind *kind) const
{
    if (!BundleShelf::validId(id)) {
        return {};
    }
    const std::pair<QString, Kind> lists[] = {{QStringLiteral("bundles"), Kind::Exam}, {QStringLiteral("lernpakete"), Kind::Lesson}};
    for (const auto &[key, listKind] : lists) {
        for (const QJsonValue &b : m_manifest.value(key).toArray()) {
            if (b.toObject().value(QStringLiteral("id")).toString() != id) {
                continue;
            }
            if (kind) {
                *kind = listKind;
            }
            return b.toObject();
        }
    }
    return {};
}

QVariantList Bundles::bundles() const
{
    QVariantList result;
    QJsonArray all = m_manifest.value(QStringLiteral("bundles")).toArray();
    const qsizetype exams = all.size();            // the exam bundles first, then the Lernpakete
    for (const QJsonValue &v : m_manifest.value(QStringLiteral("lernpakete")).toArray()) {
        all.append(v);
    }
    for (qsizetype i = 0; i < all.size(); ++i) {
        const QJsonObject b = all.at(i).toObject();
        const QString id = b.value(QStringLiteral("id")).toString();
        if (!BundleShelf::validId(id)) {
            continue;
        }
        const Kind kind = i < exams ? Kind::Exam : Kind::Lesson;
        const int version = b.value(QStringLiteral("version")).toInt();
        const BundleShelf::Bundle shelf = m_shelf->bundle(id);

        // A Lernpaket stays out of sight until its code unlocked it (or it is on the device).
        if (kind == Kind::Lesson && shelf.key.isEmpty() && shelf.version == 0) {
            continue;
        }
        qint64 size = 0;
        QStringList videos;
        for (const QJsonValue &f : b.value(QStringLiteral("videos")).toArray()) {
            size += qint64(f.toObject().value(QStringLiteral("groesse")).toDouble());
            videos << f.toObject().value(QStringLiteral("video")).toString();
        }

        State state = shelf.key.isEmpty() ? State::Locked
                    : shelf.version == 0  ? State::Unlocked
                    : shelf.version < version ? State::Update
                                              : State::Installed;
        if (kind == Kind::Lesson && !BundleLoad::knowsContent(b)) {
            state = State::Unsupported;
        }
        if (m_failed.contains(id)) {
            state = m_failed.value(id);
        }
        double progress = 0;
        if (const BundleLoad *load = m_loads.value(id)) {
            state = State::Downloading;
            progress = load->progress();
        }
        // The manifest's titles as the catalog's: titel_en where the English differs.
        const QString title = Catalog::language() == Catalog::Language::English && b.contains(QStringLiteral("titel_en"))
                                  ? b.value(QStringLiteral("titel_en")).toString()
                                  : b.value(QStringLiteral("titel")).toString();
        result << QVariantMap{{QStringLiteral("id"), id},
                              {QStringLiteral("uid"), id},         // the key of the page's rows (KeyedListModel)
                              {QStringLiteral("title"), title},
                              {QStringLiteral("kind"), QVariant::fromValue(kind)},
                              {QStringLiteral("version"), version},
                              {QStringLiteral("installed"), shelf.version},
                              {QStringLiteral("videos"), videos},
                              {QStringLiteral("size"), size},
                              {QStringLiteral("state"), QVariant::fromValue(state)},
                              {QStringLiteral("progress"), progress},
                              {QStringLiteral("hint"), b.value(QStringLiteral("hinweis")).toString()},
                              {QStringLiteral("code"), shelf.code.isEmpty() ? QString() : BundleCrypto::grouped(shelf.code)}};
    }
    return result;
}

int Bundles::updates() const
{
    int n = 0;
    for (const QVariant &b : bundles()) {
        n += b.toMap().value(QStringLiteral("state")).value<State>() == State::Update;
    }
    return n;
}

bool Bundles::codeValid(const QString &code) const
{
    return !BundleCrypto::normalized(code).isEmpty();
}

QString Bundles::grouped(const QString &code) const
{
    const QString n = BundleCrypto::normalized(code);
    return n.isEmpty() ? code : BundleCrypto::grouped(n);
}

void Bundles::unlock(const QString &input)
{
    const QString code = BundleCrypto::normalized(input);
    // A whole code whose check character does not fit has a typo; anything else is no code.
    if (code.isEmpty()) {
        emit unlockFailed(BundleCrypto::complete(input) ? UnlockError::Typo : UnlockError::Invalid);
        return;
    }
    if (m_manifest.isEmpty()) {
        emit unlockFailed(UnlockError::NoManifest);
        return;
    }
    const QJsonObject entry = m_manifest.value(QStringLiteral("codes")).toObject().value(BundleCrypto::lookupId(code)).toObject();
    const QString id = entry.value(QStringLiteral("bundle")).toString();
    if (entry.isEmpty() || manifestBundle(id).isEmpty()) {
        emit unlockFailed(UnlockError::Unknown);
        return;
    }

    // Argon2id takes a moment and 64 MiB: not on the thread that draws.
    const QByteArray salt = QByteArray::fromBase64(entry.value(QStringLiteral("salz")).toString().toLatin1());
    const QByteArray wrapped = QByteArray::fromBase64(entry.value(QStringLiteral("schluessel")).toString().toLatin1());
    const int passes = entry.value(QStringLiteral("t")).toInt();
    const int kibibytes = entry.value(QStringLiteral("m")).toInt();
    auto *watcher = new QFutureWatcher<QByteArray>(this);
    connect(watcher, &QFutureWatcher<QByteArray>::finished, this, [this, watcher, code, id] {
        watcher->deleteLater();
        m_unlocking = false;
        const QByteArray key = watcher->result();
        if (key.isEmpty()) {
            emit changed();
            emit unlockFailed(UnlockError::Wrong);
            return;
        }
        if (!m_shelf->unlock(id, code, key)) {
            m_error = tr("The code could not be saved on this device.");
        }
        emit changed();
        emit unlocked(id);
    });
    m_unlocking = true;
    emit changed();
    watcher->setFuture(QtConcurrent::run(&BundleCrypto::unwrapKey, code, id, salt, passes, kibibytes, wrapped));
}

void Bundles::load(const QString &id, Network network)
{
    Kind kind = Kind::Exam;
    const QJsonObject b = manifestBundle(id, &kind);
    const BundleShelf::Bundle shelf = m_shelf->bundle(id);
    if (b.isEmpty() || shelf.key.isEmpty() || m_loads.contains(id) || m_shelf->moving()) {
        return;
    }
    // A content format this version does not know: the page asks for an update (State::Unsupported).
    if (kind == Kind::Lesson && !BundleLoad::knowsContent(b)) {
        return;
    }
    if (network == Network::WifiOnly && wifiOnly() && !onWifi()) {
        m_failed.insert(id, State::Waiting);
        emit changed();
        return;
    }
    m_failed.remove(id);
    m_error.clear();

    const auto content = kind == Kind::Lesson ? BundleLoad::Content::Loaded : BundleLoad::Content::Ignored;
    auto *loading = new BundleLoad(*m_shelf, id, b, content, *this->network(), this);
    connect(loading, &BundleLoad::progressed, this, &Bundles::changed);
    connect(loading, &BundleLoad::installed, this, [this, id] {
        m_loads.take(id)->deleteLater();
        emit changed();
        emit installed(id);
    });
    connect(loading, &BundleLoad::failed, this, [this, id](BundleLoad::Problem problem, const QString &detail, bool outdated) {
        m_loads.take(id)->deleteLater();
        fail(id, reason(problem, detail));
        if (outdated) {
            reload();
        }
    });
    m_loads.insert(id, loading);
    emit changed();
    loading->start();
}

QString Bundles::reason(BundleLoad::Problem problem, const QString &detail)
{
    switch (problem) {
    case BundleLoad::Problem::Device: return tr("The videos could not be saved on this device.");
    case BundleLoad::Problem::FileName: return tr("The manifest names a file that cannot be loaded.");
    case BundleLoad::Problem::Network: return tr("Loading failed: %1").arg(detail);
    case BundleLoad::Problem::DamagedContent: return tr("The package's content arrived damaged; load it again.");
    case BundleLoad::Problem::DamagedVideo: return tr("A video arrived damaged; load it again.");
    case BundleLoad::Problem::ForeignContent: return tr("The package's content does not belong to it.");
    case BundleLoad::Problem::NewerContent: return tr("This package needs a newer version of Mitori.");
    }
    return {};
}

void Bundles::fail(const QString &id, const QString &why)
{
    qWarning("Bundles: %s: %s", qPrintable(id), qPrintable(why));
    m_error = why;
    m_failed.insert(id, State::Failed);
    emit changed();
}

void Bundles::cancel(const QString &id)
{
    if (!BundleShelf::validId(id)) {
        return;
    }
    if (BundleLoad *load = m_loads.take(id)) {
        load->cancel();
        load->deleteLater();
    }
    m_failed.remove(id);
    emit changed();
}

bool Bundles::remove(const QString &id)
{
    if (!BundleShelf::validId(id) || m_shelf->moving()) {
        return false;
    }
    cancel(id);
    const bool ok = m_shelf->remove(id);
    emit changed();
    return ok;
}

qint64 Bundles::freeSpace() const
{
    return DiskSpace::freeAt(m_shelf->videoRoot());
}
