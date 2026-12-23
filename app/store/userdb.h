#pragma once

#include <QList>
#include <QSqlDatabase>
#include <QString>
#include <QStringList>

#include <functional>

class QSqlQuery;

// One SQLite file of the user's (PracticeLog, CourseBook): its connection, its schema and its copy.
// The tables and what is asked of them stay with the owner.
class UserDb
{
public:
    // One version of the schema further; what fails leaves the file at the version before.
    using Step = std::function<bool(QSqlQuery &q)>;

    enum class Opened {
        Ready,
        Newer,      // a newer Mitori wrote it: version() says which schema
        Failed      // errorString() says why
    };

    explicit UserDb(const QString &name);
    ~UserDb();
    Q_DISABLE_COPY_MOVE(UserDb)

    // Opens the file and brings it to the newest schema: `steps`, the first one makes schema 1.
    Opened open(const QString &path, const QList<Step> &steps);
    // A consistent copy, also while the app writes.
    bool snapshot(const QString &path);

    QSqlDatabase connection() const { return QSqlDatabase::database(m_connection); }
    int version() const { return m_version; }
    QString errorString() const { return m_error; }

    // For the steps: all statements in order; whether a table has a column (a step that adds one
    // runs again on a file set back by hand or a test, as the steps with IF NOT EXISTS do).
    static bool run(QSqlQuery &q, const QStringList &statements);
    static bool hasColumn(QSqlQuery &q, const QString &table, const QString &column);

private:
    bool upgrade(const Step &step, int to);

    QString m_connection;
    int m_version = 0;
    QString m_error;
};
