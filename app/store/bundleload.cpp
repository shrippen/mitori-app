#include "bundleload.h"

#include <QDir>
#include <QFileInfo>
#include <QJsonArray>
#include <QJsonDocument>
#include <QNetworkAccessManager>
#include <QNetworkReply>
#include <QNetworkRequest>
#include <QRegularExpression>

namespace {

constexpr int kHttpError = 400;                 // from this status on a body is an error page
constexpr int kContentFormat = 1;               // "format" of a Lernpaket's content (inhalt.mvb)
constexpr int kTimeoutMs = 30 * 1000;           // without a byte for this long a download fails
constexpr qint64 kProgressMs = 250;             // the least time between two progress reports
const QString kContentKey = QStringLiteral("inhalt");
const QString kFormatKey = QStringLiteral("format");
const QString kFileKey = QStringLiteral("datei");
const QString kVideoKey = QStringLiteral("video");
const QString kLanguageKey = QStringLiteral("sprache");
const QString kContentFile = QStringLiteral("inhalt.json");     // the decrypted content, while loading
const QString kPart = QStringLiteral(".part");
const QString kOld = QStringLiteral(".old");

// A file's cut points from the manifest; what makes no sense is left out (the app's own time counts).
QHash<QString, BundleShelf::Cut> cutsOf(const QJsonObject &file)
{
    QHash<QString, BundleShelf::Cut> cuts;
    for (const QJsonValue &v : file.value(QStringLiteral("kapitel")).toArray()) {
        const QJsonObject k = v.toObject();
        const QString id = k.value(QStringLiteral("id")).toString();
        const QJsonValue von = k.value(QStringLiteral("von"));
        const QJsonValue bis = k.value(QStringLiteral("bis"));
        if (id.isEmpty() || !von.isDouble() || !bis.isDouble() || von.toDouble() < 0 || von.toDouble() >= bis.toDouble()) {
            continue;
        }
        cuts.insert(id, {von.toDouble(), bis.toDouble()});
    }
    return cuts;
}

// A language tag goes into a file name: letters, digits and hyphens ("en", "pt-BR").
bool plainLanguage(const QString &language)
{
    static const QRegularExpression plain(QRegularExpression::anchoredPattern(QStringLiteral("[A-Za-z0-9-]{1,16}")));
    return plain.match(language).hasMatch();
}

// Names from the manifest go into a path: only a plain file name.
bool plainFile(const QString &file)
{
    return !file.isEmpty() && !file.contains(QLatin1Char('/')) && !file.contains(QLatin1Char('\\'))
        && !file.startsWith(QLatin1Char('.'));
}

// Whether a folder has all files the shelf names for a bundle.
bool holds(const QString &folder, const BundleShelf::Bundle &loaded)
{
    if (loaded.version == 0 || loaded.files.isEmpty()) {
        return false;
    }
    for (const QString &file : loaded.files) {
        if (!QFileInfo::exists(QDir(folder).filePath(file))) {
            return false;
        }
    }
    return true;
}

} // namespace

BundleLoad::BundleLoad(BundleShelf &shelf, const QString &id, const QJsonObject &entry, Content content,
                       QNetworkAccessManager &network, QObject *parent)
    : QObject(parent)
    , m_shelf(shelf)
    , m_network(network)
    , m_id(id)
    , m_version(entry.value(QStringLiteral("version")).toInt())
    , m_folder(shelf.folder(id))
{
    if (content == Content::Loaded) {
        m_items.append({Kind::Content, entry.value(kContentKey).toObject(), {}, {}});
    }
    const QJsonArray videos = entry.value(QStringLiteral("videos")).toArray();
    for (const QJsonValue &v : videos) {
        const QJsonObject video = v.toObject();
        for (const QJsonValue &track : video.value(QStringLiteral("untertitel")).toArray()) {
            m_items.append({Kind::Subtitle, track.toObject(), video.value(kVideoKey).toString(), video.value(kFileKey).toString()});
        }
    }
    for (const QJsonValue &v : videos) {
        m_items.append({Kind::Video, v.toObject(), v.toObject().value(kVideoKey).toString(), {}});
    }
    for (const Item &item : std::as_const(m_items)) {
        m_total += sizeOf(item);
    }
}

BundleLoad::~BundleLoad()
{
    // Only while it loads: later the folder may belong to the next load of the same bundle.
    if (m_reply) {
        cancel();
    }
}

// A fresh folder next to the bundle's: the loaded version stays until the new one is complete.
void BundleLoad::start()
{
    repair(m_shelf, m_id);
    QDir().mkpath(m_folder + kPart);
    next();
}

void BundleLoad::cancel()
{
    if (m_reply) {
        m_reply->disconnect(this);
        m_reply->abort();
        m_reply->deleteLater();
        m_reply = nullptr;
    }
    if (m_part) {
        m_part->close();
    }
    QDir(m_folder + kPart).removeRecursively();
}

double BundleLoad::progress() const
{
    return m_total > 0 ? double(m_done + m_received) / double(m_total) : 0;
}

bool BundleLoad::knowsContent(const QJsonObject &entry)
{
    return entry.value(kContentKey).toObject().value(kFormatKey).toInt() == kContentFormat;
}

// A crash while loading leaves `<id>.part`; nothing loads yet, so it goes (loading() sees none).
// One during an update's swap or its undoing may leave `<id>.old`. The shelf decides which
// folder holds the loaded version: the files it names.
//   in <id>        .old is a leftover and goes
//   only in .old   <id> is an unnamed new version (or half of one): .old comes back
//   in neither     nothing is touched (a removed bundle's .old goes)
void BundleLoad::repair(const BundleShelf &shelf, const QString &id)
{
    const QString folder = shelf.folder(id);
    QDir(folder + kPart).removeRecursively();
    const QString oldDir = folder + kOld;
    if (!QFileInfo::exists(oldDir)) {
        return;
    }

    const BundleShelf::Bundle loaded = shelf.bundle(id);
    if (loaded.version == 0 || holds(folder, loaded)) {
        QDir(oldDir).removeRecursively();
        return;
    }
    if (holds(oldDir, loaded)) {
        QDir(folder).removeRecursively();
        QDir().rename(oldDir, folder);
    }
}

// A load gathers in <id>.part beside its bundle's folder. Only the shelf's ids count: a picked
// folder may hold others.
bool BundleLoad::loading(const BundleShelf &shelf)
{
    const auto bundles = shelf.bundles();
    for (auto it = bundles.cbegin(); it != bundles.cend(); ++it) {
        if (QFileInfo(shelf.folder(it.key()) + kPart).isDir()) {
            return true;
        }
    }
    return false;
}

qint64 BundleLoad::sizeOf(const Item &item)
{
    return qint64(item.entry.value(QStringLiteral("groesse")).toDouble());
}

bool BundleLoad::loadable(const Item &item)
{
    const QUrl url(item.entry.value(QStringLiteral("url")).toString());
    if (!plainFile(item.entry.value(kFileKey).toString()) || !url.isValid() || url.isRelative()) {
        return false;
    }
    return item.kind != Kind::Subtitle
        || (plainLanguage(item.entry.value(kLanguageKey).toString()) && !item.video.isEmpty() && plainFile(item.videoFile));
}

// The file a video gets on the device: "aikido-k5.mvb", version 2 → "aikido-k5.v2.mkv". With the
// version, so that a player showing the old file sees that it changed.
QString BundleLoad::plainName(const QString &file) const
{
    return QFileInfo(file).completeBaseName() + QStringLiteral(".v%1.mkv").arg(m_version);
}

// A subtitle lies beside its video: "aikido-k5.v2.mkv" + "en" → "aikido-k5.v2.mkv.en.vtt".
QString BundleLoad::nameOf(const Item &item) const
{
    if (item.kind == Kind::Content) {
        return kContentFile;
    }
    if (item.kind == Kind::Subtitle) {
        return plainName(item.videoFile) + QLatin1Char('.') + item.entry.value(kLanguageKey).toString() + QStringLiteral(".vtt");
    }
    return plainName(item.entry.value(kFileKey).toString());
}

void BundleLoad::next()
{
    if (m_items.isEmpty()) {
        install();
        return;
    }
    request(m_items.first());
}

// Every file in: the new version replaces the old one. The old one goes aside first and
// comes back if anything fails, so that a failed update does not lose it.
//   <id> → <id>.old,  <id>.part → <id>,  delete <id>.old
void BundleLoad::install()
{
    const QString oldDir = m_folder + kOld;
    QDir(oldDir).removeRecursively();
    const bool hadOld = QFileInfo::exists(m_folder);
    const bool aside = !hadOld || QDir().rename(m_folder, oldDir);
    if (!aside || !QDir().rename(m_folder + kPart, m_folder)
        || !m_shelf.installed(m_id, m_version, m_files, m_cropped, m_cuts, m_content, m_subtitles)) {
        if (aside && hadOld) {
            QDir(m_folder).removeRecursively();
            QDir().rename(oldDir, m_folder);
        }
        fail(Problem::Device);
        return;
    }
    QDir(oldDir).removeRecursively();
    emit installed();
}

void BundleLoad::request(const Item &item)
{
    if (!loadable(item)) {
        fail(Problem::FileName);
        return;
    }
    m_part = std::make_unique<QFile>(QDir(m_folder + kPart).filePath(nameOf(item)));
    if (!m_part->open(QIODevice::WriteOnly)) {
        fail(Problem::Device);
        return;
    }
    m_decryptor = std::make_unique<BundleCrypto::Decryptor>(m_shelf.bundle(m_id).key, sizeOf(item), m_part.get());
    m_sha.reset();
    m_received = 0;

    QNetworkRequest request(QUrl(item.entry.value(QStringLiteral("url")).toString()));
    request.setTransferTimeout(kTimeoutMs);
    m_reply = m_network.get(request);
    connect(m_reply, &QNetworkReply::readyRead, this, &BundleLoad::receive);
    connect(m_reply, &QNetworkReply::finished, this, &BundleLoad::finish);
}

void BundleLoad::receive()
{
    // An error page is no video: `finish` says what happened.
    if (m_reply->attribute(QNetworkRequest::HttpStatusCodeAttribute).toInt() >= kHttpError) {
        return;
    }
    const QByteArray data = m_reply->readAll();
    m_sha.addData(data);
    m_received += data.size();
    if (!m_decryptor->feed(data)) {
        m_reply->abort();
        return;
    }
    // Progress a few times a second: each report draws the page anew.
    if (m_shown.isValid() && m_shown.elapsed() < kProgressMs) {
        return;
    }
    m_shown.start();
    emit progressed();
}

void BundleLoad::finish()
{
    QNetworkReply *reply = m_reply;
    m_reply = nullptr;
    reply->deleteLater();
    const Item item = m_items.first();

    const QByteArray rest = reply->isOpen() ? reply->readAll() : QByteArray();
    m_sha.addData(rest);
    m_received += rest.size();
    const bool fed = m_decryptor->feed(rest);
    const bool ok = reply->error() == QNetworkReply::NoError && fed && m_decryptor->finish()
                    && QString::fromLatin1(m_sha.result().toHex()) == item.entry.value(QStringLiteral("sha256")).toString();
    m_part->close();
    if (!ok) {
        // Aborted: a piece did not decrypt. (Nothing for kTimeoutMs is a TimeoutError in Qt 6.12.)
        if (reply->error() != QNetworkReply::NoError && reply->error() != QNetworkReply::OperationCanceledError) {
            // The server keeps only the current version.
            fail(Problem::Network, reply->errorString(), reply->error() == QNetworkReply::ContentNotFoundError);
            return;
        }
        fail(item.kind == Kind::Content ? Problem::DamagedContent : Problem::DamagedVideo);
        return;
    }
    if (!keep(item)) {
        return;
    }
    m_done += sizeOf(item);
    m_received = 0;
    m_items.removeFirst();
    next();
}

// What the shelf gets to know of a loaded file; false when it is of no use (failed() went out then).
bool BundleLoad::keep(const Item &item)
{
    if (item.kind == Kind::Content) {
        return readContent();
    }
    const QString name = QFileInfo(*m_part).fileName();
    if (item.kind == Kind::Subtitle) {
        m_subtitles[item.video].insert(item.entry.value(kLanguageKey).toString(), name);
        return true;
    }
    m_files.insert(item.video, name);
    if (item.entry.value(QStringLiteral("beschnitten")).toBool()) {
        m_cropped << item.video;
    }
    m_cuts.insert(item.video, cutsOf(item.entry));
    return true;
}

// A Lernpaket's loaded content into m_content, and its file out of the bundle's folder.
bool BundleLoad::readContent()
{
    QFile file(m_part->fileName());
    if (!file.open(QIODevice::ReadOnly)) {
        fail(Problem::Device);
        return false;
    }
    const QByteArray data = file.readAll();
    file.close();
    file.remove();

    QJsonParseError error;
    const QJsonObject content = QJsonDocument::fromJson(data, &error).object();
    if (error.error != QJsonParseError::NoError || content.isEmpty()) {
        fail(Problem::DamagedContent);
        return false;
    }
    // Another package's content under this name would give it this one's techniques.
    if (content.value(QStringLiteral("id")).toString() != m_id) {
        fail(Problem::ForeignContent);
        return false;
    }
    if (content.value(kFormatKey).toInt() != kContentFormat) {
        fail(Problem::NewerContent);
        return false;
    }
    m_content = content;
    return true;
}

void BundleLoad::fail(Problem problem, const QString &detail, bool outdated)
{
    cancel();
    emit failed(problem, detail, outdated);
}
