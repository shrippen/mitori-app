#include "userdb.h"

#include "writeahead.h"

#include <QSqlError>
#include <QSqlQuery>
#include <QUuid>

UserDb::UserDb(const QString &name)
    : m_connection(name + QLatin1Char('-') + QUuid::createUuid().toString(QUuid::WithoutBraces))
{
}

UserDb::~UserDb()
{
    if (QSqlDatabase::contains(m_connection)) {
        connection().close();
        QSqlDatabase::removeDatabase(m_connection);
    }
}

// user_version holds the schema; each step brings it one version further.
UserDb::Opened UserDb::open(const QString &path, const QList<Step> &steps)
{
    QSqlDatabase db = QSqlDatabase::addDatabase(QStringLiteral("QSQLITE"), m_connection);
    db.setDatabaseName(path);
    if (!db.open()) {
        m_error = db.lastError().text();
        return Opened::Failed;
    }
    WriteAhead::enable(db);

    QSqlQuery q(db);
    q.exec(QStringLiteral("PRAGMA user_version"));
    // Below 0 only in a damaged file: like none.
    m_version = q.next() ? qMax(0, q.value(0).toInt()) : 0;
    q.finish();
    if (m_version > steps.size()) {
        return Opened::Newer;
    }
    while (m_version < steps.size()) {
        if (!upgrade(steps.at(m_version), m_version + 1)) {
            return Opened::Failed;
        }
        ++m_version;
    }
    return Opened::Ready;
}

// All of a step or nothing: a half-made schema would fail at every start after it.
bool UserDb::upgrade(const Step &step, int to)
{
    QSqlDatabase db = connection();
    if (!db.transaction()) {
        m_error = db.lastError().text();
        return false;
    }
    QSqlQuery q(db);
    if (!step(q) || !q.exec(QStringLiteral("PRAGMA user_version = %1").arg(to))) {
        m_error = q.lastError().text();
        q.finish();
        db.rollback();
        return false;
    }
    if (!db.commit()) {
        m_error = db.lastError().text();
        db.rollback();
        return false;
    }
    return true;
}

bool UserDb::snapshot(const QString &path)
{
    QSqlQuery q(connection());
    q.prepare(QStringLiteral("VACUUM INTO ?"));
    q.addBindValue(path);
    if (!q.exec()) {
        m_error = q.lastError().text();
        return false;
    }
    return true;
}

bool UserDb::run(QSqlQuery &q, const QStringList &statements)
{
    for (const QString &statement : statements) {
        if (!q.exec(statement)) {
            return false;
        }
    }
    return true;
}

bool UserDb::hasColumn(QSqlQuery &q, const QString &table, const QString &column)
{
    q.exec(QStringLiteral("PRAGMA table_info(%1)").arg(table));
    while (q.next()) {
        if (q.value(1).toString() == column) {
            return true;
        }
    }
    return false;
}
