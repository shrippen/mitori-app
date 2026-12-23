#pragma once

#include <QSettings>
#include <QTemporaryDir>
#include <memory>

#include "courses.h"
#include "mygrades.h"

// A new Courses with an empty book, and no practice grade or old grade stored.
inline std::unique_ptr<Courses> emptyCourses(const QTemporaryDir &dir, const Catalog &catalog)
{
    QSettings settings;
    settings.remove(QStringLiteral("practiceGrade"));
    settings.remove(QStringLiteral("programme/grade"));
    return std::make_unique<Courses>(dir.filePath(QStringLiteral("book.sqlite")), QUrl(),
                                     dir.filePath(QStringLiteral("cal.ics")), catalog);
}

inline bool pass(MyGrades &grades, const QString &discipline, const QString &grade)
{
    return grades.addGrade(discipline, grade, QStringLiteral("2024-03-01"), QString());
}
