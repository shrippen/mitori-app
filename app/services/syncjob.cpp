#include "syncjob.h"

#include "backuparchive.h"
#include "mediastore.h"
#include "userdata.h"

#include <QBuffer>
#include <QCoreApplication>
#include <QDir>
#include <QFile>
#include <QSet>
#include <QTimeZone>
#include <QVersionNumber>

#include <algorithm>

namespace {

const QString kDevices = QStringLiteral("geraete");
const QString kMedia = QStringLiteral("medien");
const QString kSuffix = QStringLiteral(".zip");
const QString kDownload = QStringLiteral("abgleich.zip");
const QString kPractice = QStringLiteral("abgleich-mitori.sqlite");
const QString kCourses = QStringLiteral("abgleich-lehrgaenge.sqlite");

QString archivePath(const QString &id)
{
    return kDevices + QLatin1Char('/') + id + kSuffix;
}

QString mediaPath(const QString &name)
{
    return kMedia + QLatin1Char('/') + name;
}

bool fromNewer(const BackupArchive::Manifest &m)
{
    return m.format > BackupArchive::kFormat
           || QVersionNumber::fromString(m.version) > QVersionNumber::fromString(QCoreApplication::applicationVersion());
}

// One run, a step after the other (syncjob.h). A step that fails says why in `out.error`.
class Run
{
public:
    explicit Run(const SyncJob::Input &input)
        : in(input)
        , dav(input.account)
        , media(input.media)
        , work(input.work)
        , own({input.practice, input.courses})
    {
        out.started = QDateTime::currentDateTimeUtc();
        QDir().mkpath(in.work);
    }

    ~Run() { clean(); }

    SyncJob::Output run()
    {
        out.ok = listFolders() && mergeOthers() && fetchMedia() && sendMedia() && (unread() || send());
        if (out.ok && out.sent) {
            dropUnnamedMedia();
        }
        out.stored = out.sent || ownThere;
        return out;
    }

private:
    const SyncJob::Input &in;
    SyncJob::Output out;
    WebDav dav;
    MediaStore media;
    QDir work;
    UserData own;

    QList<WebDav::Item> archives;                   // the other devices'
    bool ownThere = false;                          // this device's archive lies in the folder
    QHash<QString, WebDav::Item> remoteMedia;       // by name
    QHash<QString, TableMerge::Conflict> open;      // one per row, the other side's newest version
    QSet<QString> named;                            // the media this device's rows name
    QStringList orphans;                            // and those a merge made nobody's here

    bool fail(const QString &why)
    {
        out.error = why;
        return false;
    }

    UserData::Files copies() const { return {work.filePath(kPractice), work.filePath(kCourses)}; }

    void clean()
    {
        for (const QString &name : {kDownload, kPractice, kCourses}) {
            work.remove(name);
        }
    }

    bool unread() const
    {
        return std::any_of(out.devices.cbegin(), out.devices.cend(),
                           [](const SyncAccount::Device &d) { return d.archive != SyncAccount::Archive::Fine; });
    }

    // 1  The folders and what is in them.
    bool listFolders()
    {
        QList<WebDav::Item> files;
        if (!dav.ensureFolder({}) || !dav.ensureFolder(kDevices) || !dav.ensureFolder(kMedia)
            || !dav.list(kDevices, &archives) || !dav.list(kMedia, &files)) {
            return fail(dav.errorString());
        }
        for (const WebDav::Item &f : std::as_const(files)) {
            remoteMedia.insert(f.name, f);
        }

        archives.removeIf([this](const WebDav::Item &a) {
            const bool own = a.name == in.id + kSuffix;
            ownThere = ownThere || own;
            return a.folder || !a.name.endsWith(kSuffix) || own;
        });
        return true;
    }

    // The versions this device has agreed on. Its archive gone (another device deleted it as
    // damaged): nobody may have seen what it sent, so every row counts as changed since. Once: what
    // this and the next runs see is agreed on again.
    QHash<QString, QDateTime> agreed() const
    {
        QHash<QString, QDateTime> base = in.base;
        if (ownThere || in.sent == SyncAccount::Sent::No) {
            return base;
        }
        for (QDateTime &version : base) {
            version = QDateTime::fromMSecsSinceEpoch(0, QTimeZone::UTC);
        }
        return base;
    }

    // 2  Every other device's data merged in; an archive that cannot be read is only noted.
    bool mergeOthers()
    {
        QStringList held;
        for (const TableMerge::Conflict &c : in.held) {
            held << c.uid;
        }
        const TableMerge::Watch watch{agreed(), held};
        out.base = watch.base;
        for (const WebDav::Item &a : std::as_const(archives)) {
            if (!mergeOne(a, watch)) {
                return false;
            }
        }
        clean();

        // An open conflict comes from the other side's archive: unread or deleted, it stays as it was.
        // A third device's older text does not take its place.
        for (const TableMerge::Conflict &c : in.held) {
            if (!wasRead(c)) {
                keepNewest(c);
            }
        }
        out.conflicts = open.values();
        seeConflicts();
        return true;
    }

    // Of a row's conflicts with several devices the newest text is the one to choose from.
    void keepNewest(const TableMerge::Conflict &c)
    {
        const auto it = open.constFind(c.uid);
        if (it == open.cend() || it->theirsChanged < c.theirsChanged) {
            open.insert(c.uid, c);
        }
    }

    // The archive a conflict came from was read again. One written by 0.4.1 knows only the device's
    // name: one so called has to be there, and none unread.
    bool wasRead(const TableMerge::Conflict &c) const
    {
        const bool named = c.theirId.isEmpty();
        if (named && unread()) {
            return false;
        }
        return std::any_of(out.devices.cbegin(), out.devices.cend(), [&c, named](const SyncAccount::Device &d) {
            const bool same = named ? d.name == c.theirDevice : d.id == c.theirId;
            return same && d.archive == SyncAccount::Archive::Fine;
        });
    }

    // Why an archive did not come in. A fault of this device ends the sync: the archive is fine.
    bool noteUnread(SyncAccount::Device device, const BackupArchive &archive)
    {
        UserData::Merged all;
        const bool whole = archive.fault() == BackupArchive::Fault::None
                           && UserData(copies()).merge(copies(), TableMerge::Mode::Preview, &all);
        if (archive.fault() == BackupArchive::Fault::Device) {
            return fail(archive.errorString());
        }
        if (whole) {
            return fail(own.errorString());
        }

        qWarning("Sync: %s: %s", qPrintable(device.id), qPrintable(archive.errorString() + own.errorString()));
        device.archive = fromNewer(archive.manifest()) ? SyncAccount::Archive::Newer : SyncAccount::Archive::Damaged;
        if (device.archive == SyncAccount::Archive::Damaged && in.forget.contains(device.id)) {
            return dav.remove(archivePath(device.id)) || fail(dav.errorString());
        }
        out.devices << device;
        return true;
    }

    bool mergeOne(const WebDav::Item &a, const TableMerge::Watch &watch)
    {
        SyncAccount::Device device{a.name.chopped(kSuffix.size()), {}, a.modified};
        QByteArray data;
        if (!dav.get(kDevices + QLatin1Char('/') + a.name, &data)) {
            return fail(dav.errorString());
        }
        QFile file(work.filePath(kDownload));
        if (!file.open(QIODevice::ReadWrite | QIODevice::Truncate) || file.write(data) != data.size() || !file.seek(0)) {
            return fail(file.errorString());
        }

        BackupArchive archive;
        const bool read = archive.open(&file) && archive.unpack(copies().practice, copies().courses);
        const BackupArchive::Manifest m = archive.manifest();
        device.name = m.name;
        device.synced = m.created.isValid() ? m.created : a.modified;
        UserData::Merged merged;
        if (!read || !own.merge(copies(), TableMerge::Mode::Apply, &merged, watch)) {
            return noteUnread(device, archive);
        }
        out.devices << device;

        // A conflict names the device whose archive brought it.
        for (TableMerge::Conflict c : merged.conflicts()) {
            c.theirDevice = m.name.isEmpty() ? c.theirDevice : m.name;
            c.theirId = device.id;
            keepNewest(c);
        }
        out.received += merged.received();
        const QStringList names = merged.media();
        named = QSet<QString>(names.cbegin(), names.cend());
        orphans << merged.orphans();
        agree();
        return true;
    }

    // Rows alike here and there are agreed on. Counts only when this device's archive stays here
    // (unread()): sent, all its rows are the base.
    void agree()
    {
        const QHash<QString, QDateTime> here = own.versions();
        const QHash<QString, QDateTime> there = UserData(copies()).versions();
        for (auto it = there.cbegin(); it != there.cend(); ++it) {
            if (here.value(it.key()) == it.value()) {
                out.base.insert(it.key(), it.value());
            }
        }
    }

    // An open conflict has seen the other side's version: after the choice only a newer one clashes.
    void seeConflicts()
    {
        for (const TableMerge::Conflict &c : std::as_const(out.conflicts)) {
            out.base.insert(c.uid, std::max(out.base.value(c.uid), c.theirsChanged));
        }
    }

    // 3  Media: the merged rows' files down, this device's files up; a dropped one goes here.
    bool fetchMedia()
    {
        for (const QString &name : std::as_const(named)) {
            if (media.has(name) || !remoteMedia.contains(name)) {
                continue;
            }
            QByteArray data;
            if (!dav.get(mediaPath(name), &data)) {
                return fail(dav.errorString());
            }
            media.adopt(name, data);
        }
        for (const QString &name : std::as_const(orphans)) {
            if (!named.contains(name)) {
                media.remove(name);
            }
        }
        return true;
    }

    bool sendMedia()
    {
        for (const QString &name : media.names()) {
            if (remoteMedia.contains(name)) {
                continue;
            }
            QFile file(media.path(name));
            if (!file.open(QIODevice::ReadOnly)) {
                return fail(file.errorString());
            }
            if (!dav.put(mediaPath(name), file.readAll())) {
                return fail(dav.errorString());
            }
        }
        return true;
    }

    // 4  This device's data (with what came in) for the others.
    bool send()
    {
        if (!own.snapshot(copies())) {
            return fail(own.errorString());
        }
        // The base for the next sync: the versions in the archive the others get.
        UserData sent(copies());
        out.base = sent.versions();
        if (!sent.errorString().isEmpty()) {
            return fail(sent.errorString());
        }
        seeConflicts();

        QBuffer buffer;
        buffer.open(QIODevice::WriteOnly);
        const BackupArchive::Manifest manifest{BackupArchive::kFormat, QCoreApplication::applicationVersion(),
                                               QDateTime::currentDateTimeUtc(), in.rowsDevice, in.name};
        QString why;
        if (!BackupArchive::write(&buffer, copies().practice, copies().courses, media, manifest, &why,
                                  BackupArchive::Media::Leave)) {
            return fail(why);
        }
        if (!dav.put(archivePath(in.id), buffer.data())) {
            return fail(dav.errorString());
        }
        out.sent = true;
        return true;
    }

    // 5  What no row names any more, for a while. The archive just sent holds every device's rows:
    // merged with itself (a preview) it says what they name, or that it cannot be read, and then
    // nothing goes. A failed deletion waits for the next sync.
    void dropUnnamedMedia()
    {
        UserData::Merged all;
        if (!own.merge(copies(), TableMerge::Mode::Preview, &all)) {
            return;
        }
        const QStringList names = all.media();
        const QSet<QString> kept(names.cbegin(), names.cend());
        // By the server's clock, as the files' times: this device's may run ahead.
        const QDateTime old = dav.serverTime().addDays(-SyncJob::kMediaGraceDays);
        if (!old.isValid()) {
            return;
        }
        for (const WebDav::Item &f : std::as_const(remoteMedia)) {
            const bool ours = !f.folder && MediaStore::kindOf(f.name) != MediaStore::Kind::None;
            if (!ours || kept.contains(f.name) || media.has(f.name) || !f.modified.isValid() || f.modified > old) {
                continue;
            }
            if (!dav.remove(mediaPath(f.name))) {
                return;
            }
        }
    }
};

} // namespace

SyncJob::Output SyncJob::run(const Input &input)
{
    return Run(input).run();
}
