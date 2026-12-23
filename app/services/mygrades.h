#pragma once

#include <QObject>
#include <QVariantList>
#include <QtQml/qqmlregistration.h>

#include "catalog.h"

class CourseData;
class QJSEngine;
class QQmlEngine;

// The user's grades (Meine Grade) and the exams planned on courses; the waiting time before the
// next grade comes from the programme data (`wartezeit` of a grade, tools/daten.py). Kept in the
// course book, which Courses opens (CourseData): its changes and errors are this service's too.
//
// Days as "YYYY-MM-DD", as in Courses.
//
//   CourseBook (CourseData)                ──►  grades  [{uid, discipline, grade, name, day, place}]
//   + catalog (grade order, waiting times) ──►  nextGrade, waiting, nextExam
class MyGrades : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON
    Q_PROPERTY(int revision READ revision NOTIFY changed)
    // Passed grades, the latest day first: {uid, discipline, grade, name, day, place}.
    Q_PROPERTY(QVariantList grades READ grades NOTIFY changed)
    // As Courses.errorString.
    Q_PROPERTY(QString errorString READ errorString NOTIFY errorChanged)

public:
    // How a grade's waiting time stands (waiting()):
    //   First      the first grade, no waiting time
    //   FromStart  `years` after the start of training (no day known to the app)
    //   Unknown    `years` after `previous`, which is not entered
    //   Earliest   from `earliest` on (no exam day given)
    //   Fits       the exam day is on or after `earliest`
    //   TooEarly   the exam day is before `earliest`
    enum class Wait { First, FromStart, Unknown, Earliest, Fits, TooEarly };
    Q_ENUM(Wait)

    // The app's: the book of the engine's Courses.
    static MyGrades *create(QQmlEngine *engine, QJSEngine *);
    MyGrades(CourseData *data, const Catalog &catalog, QObject *parent = nullptr);

    int revision() const;
    QString errorString() const;
    QVariantList grades() const;

    // A passed grade, day as "YYYY-MM-DD"; the same grade again corrects day and place.
    Q_INVOKABLE bool addGrade(const QString &discipline, const QString &grade, const QString &day, const QString &place);
    Q_INVOKABLE bool removeGrade(const QString &uid);
    // The grades one can take in a discipline, in order: {id, name, passed}.
    Q_INVOKABLE QVariantList ladder(const QString &discipline) const;
    // The grade after the highest one passed (the first without any), or "" after the last.
    Q_INVOKABLE QString nextGrade(const QString &discipline) const;
    // The waiting time before a grade: {state (Wait), years, previous (name; for a time from the start
    // of training ""), earliest ("YYYY-MM-DD" or "")}; `day` ("YYYY-MM-DD", optional) is the planned exam day it is checked against.
    Q_INVOKABLE QVariantMap waiting(const QString &discipline, const QString &grade, const QString &day = {}) const;
    // When training began in a discipline ("YYYY-MM-DD", "" unknown), and setting it ("" removes);
    // whether a grade's waiting time there counts from it (Shinki Toho Shoden).
    Q_INVOKABLE QString trainingStart(const QString &discipline) const;
    Q_INVOKABLE bool setTrainingStart(const QString &discipline, const QString &day);
    Q_INVOKABLE bool countsFromStart(const QString &discipline) const;

    // Plans an exam on a notebook's course; an empty grade removes it.
    Q_INVOKABLE bool planExam(const QString &uid, const QString &discipline, const QString &grade);
    // The next planned exam whose course has not ended (of a discipline, or of any with ""):
    // {course, title, place, first, discipline, grade, name, days (from today to the first day,
    // 0 while it runs)}, or an empty map.
    Q_INVOKABLE QVariantMap nextExam(const QString &discipline = {}) const;

signals:
    void changed();
    void errorChanged();

private:
    CourseData *m_data;
    Catalog m_catalog;
};
