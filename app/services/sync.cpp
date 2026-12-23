#include "sync.h"

#include "backup.h"
#include "courses.h"
#include "device.h"
#include "mediastore.h"
#include "practice.h"
#include "userdata.h"

#include <QCoreApplication>
#include <QDir>
#include <QQmlEngine>
#include <QSysInfo>
#include <QtConcurrent/QtConcurrentRun>

#include <algorithm>
#include <utility>

namespace {
const QString kLocalHost = QStringLiteral("localhost");
}

Sync *Sync::create(QQmlEngine *engine, QJSEngine *)
{
    auto *sync = new Sync(nullptr);
    sync->connectData(engine->singletonInstance<Backup *>("Mitori", "Backup"),
                      engine->singletonInstance<Practice *>("Mitori", "Practice"),
                      engine->singletonInstance<Courses *>("Mitori", "Courses"));
    return sync;
}

Sync::Sync(QObject *parent)
    : Sync(Practice::defaultPath(), Courses::defaultPath(), MediaStore::defaultRoot(), SyncAccount::defaultFolder(),
           SecretStore::system(SyncAccount::defaultFolder()), parent)
{
    // After the start (the app is up first), then once a day while it runs.
    m_daily.setInterval(kDailyMs);
    connect(&m_daily, &QTimer::timeout, this, &Sync::scheduled);
    if (enabled()) {
        m_soon.start(kStartDelayMs);
        m_daily.start();
    }
}

Sync::Sync(const QString &practice, const QString &courses, const QString &media, const QString &folder,
           std::shared_ptr<SecretStore> store, QObject *parent)
    : QObject(parent)
    , m_practice(practice)
    , m_courses(courses)
    , m_media(media)
    , m_work(QDir(folder).filePath(QStringLiteral("arbeit")))
    , m_account(folder, std::move(store))
{
    m_soon.setSingleShot(true);
    connect(&m_soon, &QTimer::timeout, this, &Sync::scheduled);
    connect(&m_watcher, &QFutureWatcher<SyncJob::Output>::finished, this, &Sync::finished);
    connect(&m_account, &SyncAccount::secretChanged, this, &Sync::secretFound);
    m_account.loadSecret();
}

// Before any page connects to merged(): the services have read anew when a page reacts.
void Sync::connectData(Backup *backup, Practice *practice, Courses *courses)
{
    connect(this, &Sync::merged, practice, &Practice::refresh);
    connect(this, &Sync::merged, courses, &Courses::refresh);
    connect(backup, &Backup::restored, practice, &Practice::refresh);
    connect(backup, &Backup::restored, courses, &Courses::refresh);
    connect(backup, &Backup::replaced, this, &Sync::dataReplaced);
}

Sync::~Sync()
{
    m_watcher.waitForFinished();
}

void Sync::setEnabled(bool on)
{
    if (on == enabled()) {
        return;
    }
    m_account.setEnabled(on ? SyncAccount::Toggle::On : SyncAccount::Toggle::Off);
    if (on) {
        m_account.setReplaced(SyncAccount::Toggle::Off);
        m_account.loadSecret();
        m_daily.start();
    } else {
        m_daily.stop();
        m_soon.stop();
    }
    emit accountChanged();
}

void Sync::setAutomatic(bool on)
{
    if (on == automatic()) {
        return;
    }
    m_account.setAutomatic(on ? SyncAccount::Toggle::On : SyncAccount::Toggle::Off);
    emit accountChanged();
}

// The name the user gave, else the computer's (a phone's host name says nothing: its system).
QString Sync::deviceName() const
{
    const QString name = m_account.name();
    if (!name.isEmpty()) {
        return name;
    }
    const QString host = QSysInfo::machineHostName();
    return host.isEmpty() || host == kLocalHost ? QSysInfo::prettyProductName() : host;
}

void Sync::setAccount(const QString &server, const QString &user, const QString &password, const QString &name)
{
    WebDav::Account a = m_account.account();
    QString folder = server.trimmed();
    if (!folder.isEmpty() && !folder.endsWith(QLatin1Char('/'))) {
        folder += QLatin1Char('/');
    }
    if (!folder.isEmpty() && !folder.contains(QStringLiteral("://"))) {
        folder.prepend(QStringLiteral("https://"));
    }
    a.folder = QUrl(folder);
    a.user = user.trimmed();
    if (!password.isEmpty()) {
        a.password = password;
    }
    m_account.setAccount(a);
    m_account.setName(name);
    emit accountChanged();
}

Sync::PasswordNote Sync::passwordNote() const
{
    switch (m_account.secret()) {
    case SyncAccount::Secret::Moving:
        return PasswordNote::MovingToStore;
    case SyncAccount::Secret::File:
        return PasswordNote::RefusedByStore;
    case SyncAccount::Secret::NotRemoved:
        return PasswordNote::NotRemovedFromFile;
    case SyncAccount::Secret::NotRecorded:
        return PasswordNote::NotRecorded;
    case SyncAccount::Secret::NotSaved:
        return PasswordNote::NotSaved;
    case SyncAccount::Secret::Unreadable:
        return PasswordNote::Unreadable;
    default:
        return PasswordNote::NoNote;
    }
}

bool Sync::passwordInFile() const
{
    const PasswordNote note = passwordNote();
    return note == PasswordNote::MovingToStore || note == PasswordNote::RefusedByStore
           || note == PasswordNote::NotRemovedFromFile
           || ((note == PasswordNote::NotRecorded || note == PasswordNote::NotSaved) && m_account.fileHoldsPassword());
}

void Sync::scheduled()
{
    if (!passwordUnreadable()) {
        syncNow();
    }
}

bool Sync::syncNow()
{
    // One runs: another follows it (a change after its snapshot would wait for the next day).
    if (m_busy) {
        m_again = true;
        return true;
    }
    const WebDav::Account account = m_account.account();
    if (!enabled() || !account.folder.isValid() || account.folder.isEmpty() || account.user.isEmpty()) {
        setError(tr("Enter the server, user and app password first."));
        return false;
    }

    // The password is still on its way: the sync follows (secretFound). An unreadable one is
    // asked for again; without a password the server would only count a failed login.
    if (m_account.secret() == SyncAccount::Secret::Unreadable) {
        m_account.loadSecret();
    }
    if (m_account.secret() == SyncAccount::Secret::Asking && account.password.isEmpty()) {
        m_waiting = true;
        setError(tr("Waiting for the system's key store …"));
        return true;
    }
    if (account.password.isEmpty()) {
        setError(tr("Enter the server, user and app password first."));
        return false;
    }

    const SyncJob::Input input{account,  m_account.id(), deviceName(), deviceId(),     m_account.base(),
                               m_account.conflicts(), m_practice, m_courses, m_media, m_work,
                               m_account.sent(), std::exchange(m_forget, {})};
    m_busy = true;
    emit busyChanged();
    m_watcher.setFuture(QtConcurrent::run(&SyncJob::run, input));
    return true;
}

void Sync::secretFound()
{
    emit accountChanged();

    // The answer a sync waited for.
    if (!m_waiting || m_account.secret() == SyncAccount::Secret::Asking) {
        return;
    }
    m_waiting = false;
    if (passwordUnreadable()) {
        setError(tr("The key store did not give out the app password: see the note at the password."));
        return;
    }
    if (!enabled()) {
        setError({});
        return;
    }
    syncNow();
}

void Sync::touched()
{
    if (enabled() && automatic() && !m_merging) {
        m_soon.start(kAfterChangeMs);
    }
}

void Sync::wait()
{
    m_watcher.waitForFinished();
    finished();
}

void Sync::finished()
{
    if (!m_busy) {
        return;
    }
    m_busy = false;
    if (m_again) {
        m_again = false;
        m_soon.start(kAfterChangeMs);
    }
    const SyncJob::Output out = m_watcher.result();
    if (out.ok) {
        keepDevices(out.devices);
        m_account.setConflicts(out.conflicts);
        m_account.setBase(out.base);
        m_account.setSent(out.stored ? SyncAccount::Sent::Yes : SyncAccount::Sent::No);
        m_error = out.sent ? QString() : tr("Your data was not sent: one device's data on the server cannot be read.");
    }
    if (out.ok && out.sent) {
        m_account.setLast(out.started);
    }
    if (!out.ok) {
        m_error = tr("The sync failed: %1").arg(out.error);
    }
    emit busyChanged();
    emit stateChanged();
    if (out.received > 0 || !out.conflicts.isEmpty()) {
        announce();
    }
}

// An archive nobody can read has no name: the one last seen stays.
void Sync::keepDevices(QList<SyncAccount::Device> devices)
{
    const QList<SyncAccount::Device> before = m_account.devices();
    for (SyncAccount::Device &d : devices) {
        const auto same = std::find_if(before.cbegin(), before.cend(), [&d](const auto &b) { return b.id == d.id; });
        if (d.name.isEmpty() && same != before.cend()) {
            d.name = same->name;
        }
    }
    m_account.setDevices(devices);
}

void Sync::forgetDevice(const QString &id)
{
    m_forget << id;
    syncNow();
}

void Sync::announce()
{
    m_merging = true;
    emit merged();
    m_merging = false;
}

void Sync::dataReplaced()
{
    m_account.setConflicts({});
    if (enabled() || !m_account.account().folder.isEmpty()) {
        m_account.setReplaced(SyncAccount::Toggle::On);
    }
    m_error.clear();        // a failed run before this says nothing about the new state
    setEnabled(false);
    emit accountChanged();
    emit stateChanged();
}

void Sync::setError(const QString &error)
{
    if (m_error != error) {
        m_error = error;
        emit stateChanged();
    }
}

QVariantList Sync::devices() const
{
    QVariantList list;
    for (const SyncAccount::Device &d : m_account.devices()) {
        list << QVariantMap{{QStringLiteral("id"), d.id}, {QStringLiteral("name"), d.name},
                            {QStringLiteral("synced"), d.synced},
                            {QStringLiteral("archive"), QVariant::fromValue(Archive(d.archive))}};
    }
    return list;
}

QVariantList Sync::conflicts() const
{
    const QList<TableMerge::Conflict> open = m_account.conflicts();
    if (open.isEmpty()) {
        return {};
    }

    const QList<TableMerge::Conflict> current = UserData({m_practice, m_courses}).current(open);
    QVariantList list;
    int index = 0;
    for (const TableMerge::Conflict &c : current) {
        list << QVariantMap{{QStringLiteral("index"), index++},
                            {QStringLiteral("kind"), UserData::aboutNote(c) ? QStringLiteral("note") : QStringLiteral("entry")},
                            {QStringLiteral("parent"), c.parent},
                            {QStringLiteral("mine"), c.mine},
                            {QStringLiteral("theirs"), c.theirs},
                            {QStringLiteral("mineChanged"), c.mineChanged},
                            {QStringLiteral("theirsChanged"), c.theirsChanged},
                            {QStringLiteral("device"), c.theirDevice}};
    }
    return list;
}

bool Sync::resolve(int index, Choice choice)
{
    QList<TableMerge::Conflict> list = m_account.conflicts();
    if (m_busy || index < 0 || index >= list.size()) {
        return false;
    }
    UserData own({m_practice, m_courses});
    const bool ok = own.resolve(list.at(index), UserData::Keep(choice), QDateTime::currentDateTimeUtc(), deviceId());
    m_error = own.errorString();
    if (ok) {
        list.removeAt(index);
        m_account.setConflicts(list);
        announce();
        if (enabled()) {
            m_soon.start(kAfterChangeMs);
        }
    }
    emit stateChanged();
    return ok;
}
