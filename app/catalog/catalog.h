#pragma once

#include <QList>
#include <QObject>
#include <QString>
#include <QVariant>
#include <QVariantList>

class QLocale;

class CatalogNotifier;

// The programme data of all disciplines (mitori-daten.json, built by tools/daten.py from daten/).
// Read by services only, never by QML (agent.md, layers).
//
// The data's texts in two languages: beside a field x the data carry x_en where the English
// differs ("zusatz": "2 Arten", "zusatz_en": "2 variants"). In English every x reads as its x_en;
// ids and keys stay German. The language is the app's (Appearance sets it with its catalogs), the
// same for every Catalog; services read the texts anew on notifier().
class Catalog
{
public:
    static constexpr int kFormat = 1;  // FORMAT in tools/daten.py
    static constexpr auto kResource = ":/daten/mitori-daten.json";

    enum class Language { German, English };
    // German until Appearance sets the app's language (tests that do not).
    static Language language();
    static void setLanguage(Language language);
    static CatalogNotifier &notifier();
    // The language of a locale's texts, as the app's catalogs choose: the first of its languages
    // that has one (de, en), English (the code's) without.
    static Language languageOf(const QLocale &locale);

    // A value of other data (a Lernpaket's content) with every x replaced by its x_en, in nested
    // maps and lists too: the rule above, for the data that do not come with the catalog.
    static QVariant inEnglish(const QVariant &value);

    // The catalog in the app's resources, loaded once and shared by the services.
    static const Catalog &bundled();

    bool load(const QString &path);
    QVariantList disciplines() const;
    // Empty for an unknown id, here and below.
    QVariantMap discipline(const QString &id) const;
    // A discipline's grades in programme order, all or only those one can take an exam for.
    enum class Grades { All, Examinable };
    QVariantList grades(const QString &discipline, Grades which = Grades::All) const;
    QVariantMap grade(const QString &discipline, const QString &grade) const;
    // A discipline's short name: "Aikido".
    QString shortName(const QString &discipline) const;
    // The groups of its techniques in programme order: {id, titel, jp, art}.
    QVariantList groups(const QString &discipline) const;
    // A grade's techniques, in programme order.
    QVariantList techniques(const QString &discipline, const QString &grade) const;
    // The wait before a grade: `years` (0: none) after the previous grade or after the start of training.
    enum class After { PreviousGrade, TrainingStart };
    struct WaitingTime {
        int years = 0;
        After after = After::PreviousGrade;
    };
    WaitingTime waitingTime(const QString &discipline, const QString &grade) const;
    // The grades one can take, in programme order, with names and waiting times.
    struct Step {
        QString id;
        QString name;
        WaitingTime wait;
    };
    QList<Step> steps(const QString &discipline) const;
    // A step's name ("4. Kyu") and title ("Aikido 4. Kyu"), "" for a grade without an exam.
    QString stepName(const QString &discipline, const QString &grade) const;
    QString examTitle(const QString &discipline, const QString &grade) const;
    // The Ô-dachi numbers a Shinki Toho grade adds (Chûden: 12 to 22); `to` 0: none.
    struct FormRange {
        int from = 0;
        int to = 0;
    };
    FormRange formRange(const QString &discipline, const QString &grade) const;
    // "Aikido 5. Kyu".
    QString gradeTitle(const QString &discipline, const QString &grade) const;
    // Per video key ("aikido/k5"): datei (path in the video folder), beschnitt {hoehe, y, h, verhaeltnis}.
    QVariantMap videos() const { return m_videos; }
    // The glossary, alphabetical: per word wort, jp (or null), de (or ""), en (beside a de), kana
    // (its reading).
    QVariantList glossary() const;
    // Where the glossary's translations come from (the lexicon of shinkiryu.de and its date).
    QString glossarySource() const;
    // The data's release (STAND in mitori-daten), shown under "About Mitori" and on the booklet's title.
    QString dataVersion() const { return m_dataVersion; }
    QString errorString() const { return m_error; }

private:
    bool fail(const QString &error);

    // Per language (index: Language): German as the data have it, English with x_en in place of x.
    QVariantList m_disciplines[2];
    QVariantMap m_videos;
    QVariantList m_glossary[2];
    QString m_glossarySource[2];
    QString m_dataVersion;
    QString m_error;
};

// Tells of a change of the app's language (QEvent::LanguageChange, sent by Appearance): the
// catalog answers in it by then, so whoever keeps texts reads them anew. One per app.
//
//   Appearance: Catalog::setLanguage ──► translators ──LanguageChange──► languageChanged()
//
// One switch sends several of these events. For the data's texts, dataLanguageChanged() comes
// once, with the first; translated texts (tr) are only complete with the later languageChanged().
class CatalogNotifier : public QObject
{
    Q_OBJECT

public:
    CatalogNotifier();

signals:
    void dataLanguageChanged();
    void languageChanged();

protected:
    bool eventFilter(QObject *watched, QEvent *event) override;

private:
    Catalog::Language m_dataLanguage;  // as last told
};
