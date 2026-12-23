#include "mygrades.h"

#include "courses.h"
#include "device.h"

#include <QQmlEngine>
#include <QSet>

MyGrades *MyGrades::create(QQmlEngine *engine, QJSEngine *)
{
    return new MyGrades(engine->singletonInstance<Courses *>("Mitori", "Courses"));
}

MyGrades::MyGrades(Courses *courses, QObject *parent)
    : QObject(parent)
    , m_courses(courses)
{
    // One book: a change there (a grade here, a notebook, a merge, the language) is one here.
    connect(m_courses, &Courses::changed, this, &MyGrades::changed);
    connect(m_courses, &Courses::errorChanged, this, &MyGrades::errorChanged);
}

int MyGrades::revision() const
{
    return m_courses->revision();
}

QString MyGrades::errorString() const
{
    return m_courses->errorString();
}

QVariantList MyGrades::grades() const
{
    QVariantList result;
    if (!m_courses->m_open) {
        return result;
    }
    for (const CourseBook::Grade &g : m_courses->m_book->grades()) {
        result << QVariantMap{{QStringLiteral("uid"), g.uid},
                              {QStringLiteral("discipline"), g.discipline},
                              {QStringLiteral("grade"), g.grade},
                              {QStringLiteral("name"), m_courses->gradeName(g.discipline, g.grade)},
                              {QStringLiteral("day"), g.day.toString(Qt::ISODate)},
                              {QStringLiteral("place"), g.place}};
    }
    return result;
}

bool MyGrades::addGrade(const QString &discipline, const QString &grade, const QString &day, const QString &place)
{
    const QDate date = QDate::fromString(day, Qt::ISODate);
    if (!m_courses->m_open || m_courses->gradeName(discipline, grade).isEmpty() || !date.isValid()) {
        return false;
    }
    const CourseBook::Grade g = m_courses->m_book->addGrade({QString(), discipline, grade, date, place},
                                                             QDateTime::currentDateTimeUtc(), deviceId());
    return m_courses->saved(!g.uid.isEmpty(), tr("The grade could not be saved: %1"));
}

bool MyGrades::removeGrade(const QString &uid)
{
    return m_courses->m_open && m_courses->saved(m_courses->m_book->deleteGrade(uid, QDateTime::currentDateTimeUtc()),
                                                 tr("The grade could not be deleted: %1"));
}

QVariantList MyGrades::ladder(const QString &discipline) const
{
    QSet<QString> passed;
    if (m_courses->m_open) {
        for (const CourseBook::Grade &g : m_courses->m_book->grades()) {
            if (g.discipline == discipline) {
                passed.insert(g.grade);
            }
        }
    }
    QVariantList result;
    for (const Courses::Step &s : m_courses->steps(discipline)) {
        result << QVariantMap{{QStringLiteral("id"), s.id}, {QStringLiteral("name"), s.name},
                              {QStringLiteral("passed"), passed.contains(s.id)}};
    }
    return result;
}

// The one after the highest passed: 5. Kyu, 3. Kyu entered → 2. Kyu.
QString MyGrades::nextGrade(const QString &discipline) const
{
    const QVariantList list = ladder(discipline);
    int highest = -1;
    for (int i = 0; i < list.size(); ++i) {
        if (list.at(i).toMap().value(QStringLiteral("passed")).toBool()) {
            highest = i;
        }
    }
    return highest + 1 < list.size() ? list.at(highest + 1).toMap().value(QStringLiteral("id")).toString() : QString();
}

// 4. Kyu, 1 year after 5. Kyu (passed 2025-03-08): earliest 2026-03-08.
QVariantMap MyGrades::waiting(const QString &discipline, const QString &grade, const QString &day) const
{
    const QList<Courses::Step> list = m_courses->steps(discipline);
    const auto it = std::find_if(list.cbegin(), list.cend(), [&](const Courses::Step &s) { return s.id == grade; });
    if (it == list.cend()) {
        return {};
    }
    QVariantMap result{{QStringLiteral("years"), it->years}};
    if (!it->fromStart && (it == list.cbegin() || it->years == 0)) {
        result.insert(QStringLiteral("state"), QVariant::fromValue(Wait::First));
        return result;
    }

    // From the previous grade, or from the start of training (Shinki Toho Shoden).
    QDate passed;
    if (it->fromStart) {
        passed = m_courses->m_open ? m_courses->m_book->starts().value(discipline) : QDate();
    } else {
        const Courses::Step &previous = *(it - 1);
        result.insert(QStringLiteral("previous"), previous.name);
        for (const CourseBook::Grade &g : m_courses->m_open ? m_courses->m_book->grades() : QList<CourseBook::Grade>()) {
            if (g.discipline == discipline && g.grade == previous.id) {
                passed = g.day;
            }
        }
    }
    if (!passed.isValid()) {
        result.insert(QStringLiteral("state"), QVariant::fromValue(it->fromStart ? Wait::FromStart : Wait::Unknown));
        return result;
    }

    const QDate earliest = passed.addYears(it->years);
    result.insert(QStringLiteral("earliest"), earliest.toString(Qt::ISODate));
    const QDate exam = QDate::fromString(day, Qt::ISODate);
    const Wait state = !exam.isValid() ? Wait::Earliest : exam >= earliest ? Wait::Fits : Wait::TooEarly;
    result.insert(QStringLiteral("state"), QVariant::fromValue(state));
    return result;
}

QString MyGrades::trainingStart(const QString &discipline) const
{
    const QDate day = m_courses->m_open ? m_courses->m_book->starts().value(discipline) : QDate();
    return day.isValid() ? day.toString(Qt::ISODate) : QString();
}

bool MyGrades::setTrainingStart(const QString &discipline, const QString &day)
{
    const QDate date = QDate::fromString(day, Qt::ISODate);
    if (!m_courses->m_open || m_courses->steps(discipline).isEmpty() || (!day.isEmpty() && !date.isValid())) {
        return false;
    }
    return m_courses->saved(m_courses->m_book->setStart(discipline, date, QDateTime::currentDateTimeUtc(), deviceId()),
                 tr("The start of training could not be saved: %1"));
}

bool MyGrades::countsFromStart(const QString &discipline) const
{
    const QList<Courses::Step> list = m_courses->steps(discipline);
    return std::any_of(list.cbegin(), list.cend(), [](const Courses::Step &s) { return s.fromStart; });
}

bool MyGrades::planExam(const QString &uid, const QString &discipline, const QString &grade)
{
    const bool none = grade.isEmpty();
    if (!m_courses->m_open || (!none && m_courses->gradeName(discipline, grade).isEmpty())) {
        return false;
    }
    return m_courses->saved(m_courses->m_book->planExam(uid, none ? QString() : discipline, grade, QDateTime::currentDateTimeUtc()),
                 tr("The exam could not be planned: %1"));
}

QVariantMap MyGrades::nextExam(const QString &discipline) const
{
    if (!m_courses->m_open) {
        return {};
    }
    const QDate today = QDate::currentDate();
    const CourseBook::Course *best = nullptr;
    const QList<CourseBook::Course> list = m_courses->m_book->courses();
    for (const CourseBook::Course &c : list) {
        if (c.examGrade.isEmpty() || c.last < today || (!discipline.isEmpty() && c.examDiscipline != discipline)) {
            continue;
        }
        if (!best || c.first < best->first) {
            best = &c;
        }
    }
    if (!best) {
        return {};
    }
    return {{QStringLiteral("course"), best->uid},
            {QStringLiteral("title"), best->title},
            {QStringLiteral("place"), best->place},
            {QStringLiteral("first"), best->first.toString(Qt::ISODate)},
            {QStringLiteral("discipline"), best->examDiscipline},
            {QStringLiteral("grade"), best->examGrade},
            {QStringLiteral("name"), m_courses->examName(best->examDiscipline, best->examGrade)},
            {QStringLiteral("days"), std::max<qint64>(0, today.daysTo(best->first))}};
}
