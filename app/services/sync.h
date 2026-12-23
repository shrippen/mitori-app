#pragma once

#include "syncaccount.h"
#include "syncjob.h"

#include <QFutureWatcher>
#include <QObject>
#include <QTimer>
#include <QVariantList>
#include <QtQml/qqmlregistration.h>

class Backup;
class Courses;
class Practice;
class QJSEngine;
class QQmlEngine;

// The sync between devices over WebDAV / Nextcloud for QML (Einstellungen → Abgleich, clickdummy
// "Sicherung"): the account, "Sync now", the devices and the conflicts to solve. A sync runs on a
// thread of its own (SyncJob). It runs when the app starts, once a day, and after changes when
// `automatic`.
//
// What follows new data is joined here (connectData), not in the pages:
//
//   Sync::merged, Backup::restored  ──►  Practice::refresh, Courses::refresh
//   Backup::replaced                ──►  Sync::dataReplaced
//
//   conflict   {index, kind: "note"|"entry", parent, mine, theirs, mineChanged, theirsChanged, device}
//   device     {id, name, synced, archive}      `archive` not Fine: it could not be read, so this
//              device's data was not sent (SyncJob); errorString says so
//   resolve(index, Mine | Theirs | Both)    "Both" keeps the other text as a new note
class Sync : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON

    Q_PROPERTY(bool enabled READ enabled WRITE setEnabled NOTIFY accountChanged)
    Q_PROPERTY(bool automatic READ automatic WRITE setAutomatic NOTIFY accountChanged)
    Q_PROPERTY(bool afterReplace READ afterReplace NOTIFY accountChanged)
    Q_PROPERTY(QString server READ server NOTIFY accountChanged)
    // The password goes to this server unencrypted (http).
    Q_PROPERTY(bool openConnection READ openConnection NOTIFY accountChanged)
    Q_PROPERTY(QString user READ user NOTIFY accountChanged)
    Q_PROPERTY(bool hasPassword READ hasPassword NOTIFY accountChanged)
    // Why the password is not simply in the key store; the settings say so.
    Q_PROPERTY(PasswordNote passwordNote READ passwordNote NOTIFY accountChanged)
    Q_PROPERTY(bool passwordInFile READ passwordInFile NOTIFY accountChanged)
    // It survives a restart as it is (not: known right now).
    Q_PROPERTY(bool passwordSaved READ passwordSaved NOTIFY accountChanged)
    Q_PROPERTY(QString deviceName READ deviceName NOTIFY accountChanged)
    Q_PROPERTY(bool busy READ busy NOTIFY busyChanged)
    Q_PROPERTY(QDateTime lastSync READ lastSync NOTIFY stateChanged)
    Q_PROPERTY(QVariantList devices READ devices NOTIFY stateChanged)
    Q_PROPERTY(QVariantList conflicts READ conflicts NOTIFY stateChanged)
    Q_PROPERTY(QString errorString READ errorString NOTIFY stateChanged)

public:
    // As UserData::Keep, for QML.
    enum class Choice { Mine, Theirs, Both };
    Q_ENUM(Choice)

    // A device's archive in the folder (SyncAccount::Archive for QML).
    enum class Archive { Fine, Damaged, Newer };
    Q_ENUM(Archive)

    enum class PasswordNote { NoNote, MovingToStore, RefusedByStore, NotRemovedFromFile, NotRecorded, NotSaved, Unreadable };
    Q_ENUM(PasswordNote)

    // QML's singleton, joined with the engine's services. No default parent: QML would take the
    // constructor over create().
    static Sync *create(QQmlEngine *engine, QJSEngine *);
    explicit Sync(QObject *parent);
    // For tests: files, folders and key store of their own, no timers.
    Sync(const QString &practice, const QString &courses, const QString &media, const QString &folder,
         std::shared_ptr<SecretStore> store, QObject *parent = nullptr);
    ~Sync() override;
    // create() does this; tests with services of their own.
    void connectData(Backup *backup, Practice *practice, Courses *courses);

    bool enabled() const { return m_account.enabled(); }
    void setEnabled(bool on);
    bool automatic() const { return m_account.automatic(); }
    void setAutomatic(bool on);
    // The data was replaced (dataReplaced) and the sync not turned on since: turning it on brings back
    // what other devices hold, the settings say so.
    bool afterReplace() const { return m_account.replaced(); }
    QString server() const { return m_account.account().folder.toString(); }
    bool openConnection() const { return WebDav::isOpen(m_account.account().folder); }
    QString user() const { return m_account.account().user; }
    bool hasPassword() const { return m_account.secret() != SyncAccount::Secret::None; }
    PasswordNote passwordNote() const;
    bool passwordSaved() const { return m_account.passwordSaved(); }
    bool passwordInFile() const;
    bool passwordUnreadable() const { return m_account.secret() == SyncAccount::Secret::Unreadable; }
    QString deviceName() const;
    bool busy() const { return m_busy; }
    QDateTime lastSync() const { return m_account.last(); }
    QVariantList devices() const;
    QVariantList conflicts() const;
    QString errorString() const { return m_error; }

    // The folder on the server (https://…/remote.php/dav/files/<user>/Mitori/; https where none is
    // given), the user and an
    // app password ("" keeps the saved one), this device's name.
    Q_INVOKABLE void setAccount(const QString &server, const QString &user, const QString &password,
                                const QString &name);
    // Starts a sync unless one runs (or once the key store answered); false when there is no account.
    Q_INVOKABLE bool syncNow();
    // A change was made: with `automatic`, a sync follows soon.
    Q_INVOKABLE void touched();
    // Deletes a device's damaged archive from the folder, then syncs. The device itself keeps its
    // data and sends it again with its next sync.
    Q_INVOKABLE void forgetDevice(const QString &id);
    Q_INVOKABLE bool resolve(int index, Choice choice);
    // The device's data was replaced by a backup (not during a sync, see `busy`): sync off, else
    // the next run merges what the other devices' archives hold: rows the backup lacks come back
    // (ratings and exam rounds have no deletion marks), and a newer change or deletion there takes
    // what the backup restored. Open conflicts go: they name rows that are gone.
    void dataReplaced();

    // Waits for a running sync (tests).
    void wait();

    static constexpr int kStartDelayMs = 5 * 1000;
    static constexpr int kAfterChangeMs = 30 * 1000;
    static constexpr int kDailyMs = 24 * 60 * 60 * 1000;

signals:
    void accountChanged();
    void busyChanged();
    void stateChanged();
    void merged();

private slots:
    // What the timers start. Not the button: a store that refused is asked again only by it, not
    // with a prompt every 30 s.
    void scheduled();

private:
    void finished();
    void setError(const QString &error);
    void announce();
    void secretFound();
    void keepDevices(QList<SyncAccount::Device> devices);

    QString m_practice;
    QString m_courses;
    QString m_media;
    QString m_work;
    SyncAccount m_account;
    QFutureWatcher<SyncJob::Output> m_watcher;
    QTimer m_soon;
    QTimer m_daily;
    QString m_error;
    QStringList m_forget;       // for the next run
    bool m_busy = false;
    bool m_merging = false;     // while merged() runs: the services reading anew are no change
    bool m_again = false;       // asked for while one ran
    bool m_waiting = false;     // asked for before the key store answered
};
