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
