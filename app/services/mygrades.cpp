#include "mygrades.h"

#include "coursedata.h"
#include "courses.h"
#include "device.h"

#include <QQmlEngine>
#include <QSet>

MyGrades *MyGrades::create(QQmlEngine *engine, QJSEngine *)
{
    const Courses *courses = engine->singletonInstance<Courses *>("Mitori", "Courses");
    return new MyGrades(courses->data(), Catalog::bundled());
}

MyGrades::MyGrades(CourseData *data, const Catalog &catalog, QObject *parent)
    : QObject(parent)
    , m_data(data)
    , m_catalog(catalog)
{
    // One book: a change there (a grade here, a notebook, a merge, the language) is one here.
    connect(m_data, &CourseData::changed, this, &MyGrades::changed);
    connect(m_data, &CourseData::errorChanged, this, &MyGrades::errorChanged);
}

int MyGrades::revision() const
{
    return m_data->revision();
}

QString MyGrades::errorString() const
{
    return m_data->errorString();
}

QVariantList MyGrades::grades() const
{
    QVariantList result;
    if (!m_data->isOpen()) {
        return result;
    }
    for (const CourseBook::Grade &g : m_data->book().grades()) {
        result << QVariantMap{{QStringLiteral("uid"), g.uid},
                              {QStringLiteral("discipline"), g.discipline},
                              {QStringLiteral("grade"), g.grade},
                              {QStringLiteral("name"), m_catalog.stepName(g.discipline, g.grade)},
                              {QStringLiteral("day"), g.day.toString(Qt::ISODate)},
                              {QStringLiteral("place"), g.place}};
    }
    return result;
}

bool MyGrades::addGrade(const QString &discipline, const QString &grade, const QString &day, const QString &place)
{
    const QDate date = QDate::fromString(day, Qt::ISODate);
    if (!m_data->isOpen() || m_catalog.stepName(discipline, grade).isEmpty() || !date.isValid()) {
        return false;
    }
    const CourseBook::Grade g = m_data->book().addGrade({QString(), discipline, grade, date, place},
                                                        QDateTime::currentDateTimeUtc(), deviceId());
    return m_data->saved(!g.uid.isEmpty(), tr("The grade could not be saved: %1"));
}

bool MyGrades::removeGrade(const QString &uid)
{
    return m_data->isOpen() && m_data->saved(m_data->book().deleteGrade(uid, QDateTime::currentDateTimeUtc()),
                                             tr("The grade could not be deleted: %1"));
}

QVariantList MyGrades::ladder(const QString &discipline) const
{
    QSet<QString> passed;
    if (m_data->isOpen()) {
        for (const CourseBook::Grade &g : m_data->book().grades()) {
            if (g.discipline == discipline) {
                passed.insert(g.grade);
            }
        }
    }
    QVariantList result;
    for (const Catalog::Step &s : m_catalog.steps(discipline)) {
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
    const QList<Catalog::Step> list = m_catalog.steps(discipline);
    const auto it = std::find_if(list.cbegin(), list.cend(), [&](const Catalog::Step &s) { return s.id == grade; });
    if (it == list.cend()) {
        return {};
    }
    const int years = it->wait.years;
    const bool fromStart = it->wait.after == Catalog::After::TrainingStart;
    QVariantMap result{{QStringLiteral("years"), years}};
    if (!fromStart && (it == list.cbegin() || years == 0)) {
        result.insert(QStringLiteral("state"), QVariant::fromValue(Wait::First));
        return result;
    }

    // From the previous grade, or from the start of training (Shinki Toho Shoden).
    QDate passed;
    if (fromStart) {
        passed = m_data->isOpen() ? m_data->book().starts().value(discipline) : QDate();
    } else {
        const Catalog::Step &previous = *(it - 1);
        result.insert(QStringLiteral("previous"), previous.name);
        for (const CourseBook::Grade &g : m_data->isOpen() ? m_data->book().grades() : QList<CourseBook::Grade>()) {
            if (g.discipline == discipline && g.grade == previous.id) {
                passed = g.day;
            }
        }
    }
    if (!passed.isValid()) {
        result.insert(QStringLiteral("state"), QVariant::fromValue(fromStart ? Wait::FromStart : Wait::Unknown));
        return result;
    }

    const QDate earliest = passed.addYears(years);
    result.insert(QStringLiteral("earliest"), earliest.toString(Qt::ISODate));
    const QDate exam = QDate::fromString(day, Qt::ISODate);
    const Wait state = !exam.isValid() ? Wait::Earliest : exam >= earliest ? Wait::Fits : Wait::TooEarly;
    result.insert(QStringLiteral("state"), QVariant::fromValue(state));
    return result;
}

QString MyGrades::trainingStart(const QString &discipline) const
{
    const QDate day = m_data->isOpen() ? m_data->book().starts().value(discipline) : QDate();
    return day.isValid() ? day.toString(Qt::ISODate) : QString();
}

bool MyGrades::setTrainingStart(const QString &discipline, const QString &day)
{
    const QDate date = QDate::fromString(day, Qt::ISODate);
    if (!m_data->isOpen() || m_catalog.steps(discipline).isEmpty() || (!day.isEmpty() && !date.isValid())) {
        return false;
    }
    return m_data->saved(m_data->book().setStart(discipline, date, QDateTime::currentDateTimeUtc(), deviceId()),
                         tr("The start of training could not be saved: %1"));
}

bool MyGrades::countsFromStart(const QString &discipline) const
{
    const QList<Catalog::Step> list = m_catalog.steps(discipline);
    return std::any_of(list.cbegin(), list.cend(),
                       [](const Catalog::Step &s) { return s.wait.after == Catalog::After::TrainingStart; });
}

bool MyGrades::planExam(const QString &uid, const QString &discipline, const QString &grade)
{
    const bool none = grade.isEmpty();
    if (!m_data->isOpen() || (!none && m_catalog.stepName(discipline, grade).isEmpty())) {
        return false;
    }
    return m_data->saved(m_data->book().planExam(uid, none ? QString() : discipline, grade, QDateTime::currentDateTimeUtc()),
                         tr("The exam could not be planned: %1"));
}

QVariantMap MyGrades::nextExam(const QString &discipline) const
{
    if (!m_data->isOpen()) {
        return {};
    }
    const QDate today = QDate::currentDate();
    const CourseBook::Course *best = nullptr;
    const QList<CourseBook::Course> list = m_data->book().courses();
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
            {QStringLiteral("name"), m_catalog.examTitle(best->examDiscipline, best->examGrade)},
            {QStringLiteral("days"), std::max<qint64>(0, today.daysTo(best->first))}};
}
