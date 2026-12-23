#pragma once

#include <QObject>
#include <QString>
#include <memory>

#include "coursebook.h"

// The opened course book, shared by Courses (which owns it) and MyGrades: one revision and one
// error, so both see each other's changes. Not for QML.
class CourseData : public QObject
{
    Q_OBJECT

public:
    CourseData();

    // `what` here and in saved() is the caller's error text, "%1" the store's.
    bool open(const QString &path, const QString &what);
    bool isOpen() const { return m_open; }
    CourseBook &book() const { return *m_book; }
    int revision() const { return m_revision; }
    // Why the book could not be opened or the last change not saved; empty when all is well.
    QString errorString() const { return m_error; }

    // What the book's readers see has changed (a merge, the language).
    void touch();
    // After a change: the new revision, or the error with what went wrong.
    bool saved(bool ok, const QString &what);
    // An error of another kind (an export), and its end.
    void fail(const QString &error);
    void clearError();

signals:
    void changed();
    // A change was saved (after changed()).
    void written();
    void errorChanged();

private:
    void setStoreError(const QString &what);

    std::unique_ptr<CourseBook> m_book;
    QString m_error;
    bool m_open = false;
    int m_revision = 0;
};
