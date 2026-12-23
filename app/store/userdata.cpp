#include "userdata.h"

#include "coursebook.h"
#include "practicelog.h"

namespace {

int rows(const TableMerge::Result &r)
{
    int n = 0;
    for (const int added : r.added) {
        n += added;
    }
    for (const int changed : r.changed) {
        n += changed;
    }
    return n;
}

// The row's text now, or as the merge saw it when the row is gone.
template<typename Rows>
QString textNow(const Rows &rows, const TableMerge::Conflict &c)
{
    for (const auto &row : rows) {
        if (row.uid == c.uid) {
            return row.text;
        }
    }
    return c.mine;
}

} // namespace

int UserData::Merged::received() const
{
    return rows(log) + rows(book);
}

bool UserData::snapshot(const Files &to)
{
    PracticeLog log;
    if (!log.open(m_files.practice) || !log.snapshot(to.practice)) {
        m_error = log.errorString();
        return false;
    }
    CourseBook book;
    if (!book.open(m_files.courses) || !book.snapshot(to.courses)) {
        m_error = book.errorString();
        return false;
    }
    return true;
}

bool UserData::merge(const Files &other, TableMerge::Mode mode, Merged *merged, const TableMerge::Watch &watch)
{
    PracticeLog log;
    if (!log.open(m_files.practice) || !log.merge(other.practice, mode, &merged->log, watch)) {
        m_error = log.errorString();
        return false;
    }
    CourseBook book;
    if (!book.open(m_files.courses) || !book.merge(other.courses, mode, &merged->book, watch)) {
        m_error = book.errorString();
        return false;
    }
    return true;
}

bool UserData::replace(const Files &other)
{
    return TableMerge::replace({{m_files.practice, other.practice, PracticeLog::tables()},
                                {m_files.courses, other.courses, CourseBook::tables()}}, &m_error);
}

QHash<QString, QDateTime> UserData::versions()
{
    PracticeLog log;
    CourseBook book;
    if (!log.open(m_files.practice)) {
        m_error = log.errorString();
        return {};
    }
    if (!book.open(m_files.courses)) {
        m_error = book.errorString();
        return {};
    }
    QHash<QString, QDateTime> all = log.noteVersions();
    all.insert(book.entryVersions());
    return all;
}

bool UserData::aboutNote(const TableMerge::Conflict &c)
{
    return c.table == QLatin1String("notes");
}

QList<TableMerge::Conflict> UserData::current(QList<TableMerge::Conflict> conflicts) const
{
    PracticeLog log;
    CourseBook book;
    if (!log.open(m_files.practice) || !book.open(m_files.courses)) {
        return conflicts;
    }
    for (TableMerge::Conflict &c : conflicts) {
        c.mine = aboutNote(c) ? textNow(log.notes(c.parent), c) : textNow(book.entries(c.parent), c);
    }
    return conflicts;
}

bool UserData::resolve(const TableMerge::Conflict &c, Keep keep, const QDateTime &at, const QString &device)
{
    if (aboutNote(c)) {
        PracticeLog log;
        const bool ok = log.open(m_files.practice)
            && log.changeNote(c.uid, keep == Keep::Theirs ? c.theirs : textNow(log.notes(c.parent), c), at)
            && (keep != Keep::Both || !log.addNote(c.parent, c.theirs, at, device).uid.isEmpty());
        m_error = ok ? QString() : log.errorString();
        return ok;
    }
    CourseBook book;
    const bool ok = book.open(m_files.courses)
        && book.changeEntry(c.uid, keep == Keep::Theirs ? c.theirs : textNow(book.entries(c.parent), c), at)
        && (keep != Keep::Both || !book.addEntry(c.parent, c.theirs, at, device).uid.isEmpty());
    m_error = ok ? QString() : book.errorString();
    return ok;
}
