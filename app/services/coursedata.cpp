#include "coursedata.h"

CourseData::CourseData()
    : m_book(std::make_unique<CourseBook>())
{
}

bool CourseData::open(const QString &path, const QString &what)
{
    m_open = m_book->open(path);
    if (!m_open) {
        setStoreError(what);
    }
    return m_open;
}

void CourseData::touch()
{
    ++m_revision;
    emit changed();
}

bool CourseData::saved(bool ok, const QString &what)
{
    if (!ok) {
        setStoreError(what);
        emit errorChanged();
        return false;
    }
    touch();
    emit written();
    clearError();
    return true;
}

void CourseData::fail(const QString &error)
{
    m_error = error;
    emit errorChanged();
}

void CourseData::clearError()
{
    if (m_error.isEmpty()) {
        return;
    }
    m_error.clear();
    emit errorChanged();
}

void CourseData::setStoreError(const QString &what)
{
    m_error = what.arg(m_book->errorString());
    qWarning("Courses: %s", qPrintable(m_error));
}
