#include <QFile>
#include <QLocale>
#include <QRegularExpression>
#include <QSignalSpy>
#include <QTemporaryDir>
#include <QTest>

#include "catalog.h"

class TstCatalog : public QObject
{
    Q_OBJECT

private slots:
    void loadsAllDisciplines()
    {
        Catalog catalog;
        QVERIFY2(catalog.load(QStringLiteral(MITORI_DATEN_JSON)), qPrintable(catalog.errorString()));
        QStringList ids;
        for (const QVariant &discipline : catalog.disciplines()) {
            const QVariantMap map = discipline.toMap();
            ids << map.value(QStringLiteral("id")).toString();
            QVERIFY(!map.value(QStringLiteral("grade")).toList().isEmpty());
        }
        QCOMPARE(ids, (QStringList{QStringLiteral("aikido"), QStringLiteral("daitoryu"), QStringLiteral("shinkitoho")}));
    }

    // A discipline, its grades and a grade's title by id; unknown ids are empty.
    void findsById()
    {
        Catalog catalog;
        QVERIFY(catalog.load(QStringLiteral(MITORI_DATEN_JSON)));
        const QString aikido = QStringLiteral("aikido");
        const QString k5 = QStringLiteral("k5");
        QCOMPARE(catalog.discipline(aikido).value(QStringLiteral("kurzname")).toString(), QStringLiteral("Aikido"));
        QCOMPARE(catalog.grade(aikido, k5).value(QStringLiteral("name")).toString(), QStringLiteral("5. Kyu"));
        QCOMPARE(catalog.gradeTitle(aikido, k5), QStringLiteral("Aikido 5. Kyu"));

        QVERIFY(catalog.discipline(QStringLiteral("kendo")).isEmpty());
        QVERIFY(catalog.grades(QStringLiteral("kendo")).isEmpty());
        QVERIFY(catalog.grade(aikido, QStringLiteral("k99")).isEmpty());
        QCOMPARE(catalog.gradeTitle(aikido, QStringLiteral("k99")), QString());

        qsizetype all = 0;
        qsizetype examinable = 0;
        for (const QVariant &v : catalog.disciplines()) {
            const QString id = v.toMap().value(QStringLiteral("id")).toString();
            all += catalog.grades(id).size();
            for (const QVariant &g : catalog.grades(id, Catalog::Grades::Examinable)) {
                QVERIFY(g.toMap().value(QStringLiteral("pruefbar"), true).toBool());
                ++examinable;
            }
        }
        QVERIFY(examinable > 0);
        QVERIFY(examinable < all);
    }

    // The questions about a discipline's and a grade's fields; unknown ids are empty.
    void answersFields()
    {
        Catalog catalog;
        QVERIFY(catalog.load(QStringLiteral(MITORI_DATEN_JSON)));
        const QString aikido = QStringLiteral("aikido");
        const QString toho = QStringLiteral("shinkitoho");
        QCOMPARE(catalog.shortName(aikido), QStringLiteral("Aikido"));
        QVERIFY(catalog.shortName(QStringLiteral("kendo")).isEmpty());
        QVERIFY(!catalog.groups(aikido).isEmpty());

        const QVariantList techniques = catalog.techniques(aikido, QStringLiteral("k5"));
        QVERIFY(!techniques.isEmpty());
        for (const QVariant &t : techniques) {
            QCOMPARE(t.toMap().value(QStringLiteral("grad")).toString(), QStringLiteral("k5"));
        }
        QVERIFY(catalog.techniques(aikido, QStringLiteral("k99")).isEmpty());

        const Catalog::WaitingTime k4 = catalog.waitingTime(aikido, QStringLiteral("k4"));
        QVERIFY(k4.years > 0);
        QCOMPARE(k4.after, Catalog::After::PreviousGrade);
        QCOMPARE(catalog.waitingTime(toho, QStringLiteral("shoden")).after, Catalog::After::TrainingStart);
        QCOMPARE(catalog.waitingTime(aikido, QStringLiteral("k99")).years, 0);

        // The forms of a grade follow those of the grade before.
        const Catalog::FormRange shoden = catalog.formRange(toho, QStringLiteral("shoden"));
        const Catalog::FormRange chuden = catalog.formRange(toho, QStringLiteral("chuden"));
        QCOMPARE(shoden.from, 1);
        QCOMPARE(chuden.from, shoden.to + 1);
        QVERIFY(chuden.to >= chuden.from);
        QCOMPARE(catalog.formRange(toho, QStringLiteral("k99")).to, 0);
    }

    // The grades one can take: in order, with names and waiting times; Hôshu has no exam.
    void listsSteps()
    {
        Catalog catalog;
        QVERIFY(catalog.load(QStringLiteral(MITORI_DATEN_JSON)));
        const QString aikido = QStringLiteral("aikido");
        const QString toho = QStringLiteral("shinkitoho");
        const QString hoshu = QStringLiteral("hoshu");

        const QList<Catalog::Step> steps = catalog.steps(aikido);
        QCOMPARE(steps.at(0).id, QStringLiteral("k5"));
        QCOMPARE(steps.at(0).name, QStringLiteral("5. Kyu"));
        QCOMPARE(steps.at(0).wait.years, 0);
        QCOMPARE(steps.at(1).id, QStringLiteral("k4"));
        QCOMPARE(steps.at(1).wait.years, 1);
        QCOMPARE(catalog.steps(toho).size(), catalog.grades(toho, Catalog::Grades::Examinable).size());
        QCOMPARE(catalog.steps(toho).first().wait.after, Catalog::After::TrainingStart);
        QVERIFY(catalog.steps(QStringLiteral("kendo")).isEmpty());

        QCOMPARE(catalog.stepName(aikido, QStringLiteral("k4")), QStringLiteral("4. Kyu"));
        QCOMPARE(catalog.examTitle(aikido, QStringLiteral("k4")), QStringLiteral("Aikido 4. Kyu"));
        QVERIFY(!catalog.grade(toho, hoshu).isEmpty());
        QVERIFY(catalog.stepName(toho, hoshu).isEmpty());
        QVERIFY(catalog.examTitle(toho, hoshu).isEmpty());
        QVERIFY(catalog.examTitle(aikido, QStringLiteral("k99")).isEmpty());
    }

    void dataVersionIsThere()
    {
        Catalog catalog;
        QVERIFY(catalog.load(QStringLiteral(MITORI_DATEN_JSON)));
        QVERIFY(QRegularExpression(QStringLiteral("^\\d{4}\\.\\d{1,2}\\.\\d+$")).match(catalog.dataVersion()).hasMatch());

        QTemporaryDir dir;
        const QString path = dir.filePath(QStringLiteral("alt.json"));
        QFile file(path);
        QVERIFY(file.open(QIODevice::WriteOnly));
        file.write(R"({"format": 1, "disziplinen": [{"id": "aikido"}]})");
        file.close();
        QVERIFY(!catalog.load(path));
        QVERIFY(catalog.errorString().contains(QLatin1String("data version")));
    }

    void loadsGlossary()
    {
        Catalog catalog;
        QVERIFY(catalog.load(QStringLiteral(MITORI_DATEN_JSON)));
        QVERIFY(catalog.glossary().size() > 219);       // the lexicon's words and more
        QVERIFY(catalog.glossarySource().contains(QLatin1String("shinkiryu.de")));
        const QVariantMap first = catalog.glossary().constFirst().toMap();
        QCOMPARE(first.value(QStringLiteral("wort")).toString(), QStringLiteral("Ago"));
        QCOMPARE(first.value(QStringLiteral("kana")).toString(), QStringLiteral("あご"));
    }

    // English: every field x reads as its x_en where the data have one (the grades, a Kamae
    // position, a comment, the admission list); ids, Japanese names and the videos stay.
    void englishInPlaceOfGerman()
    {
        Catalog catalog;
        QVERIFY(catalog.load(QStringLiteral(MITORI_DATEN_JSON)));
        const auto aikidoIn = [&catalog](Catalog::Language language) {
            Catalog::setLanguage(language);
            return catalog.disciplines().constFirst().toMap();
        };
        const QVariantMap german = aikidoIn(Catalog::Language::German);
        const QVariantMap english = aikidoIn(Catalog::Language::English);
        Catalog::setLanguage(Catalog::Language::German);

        const auto firstGrade = [](const QVariantMap &d) { return d.value(QStringLiteral("grade")).toList().constFirst().toMap(); };
        QCOMPARE(firstGrade(german).value(QStringLiteral("name")).toString(), QStringLiteral("5. Kyu"));
        QCOMPARE(firstGrade(english).value(QStringLiteral("name")).toString(), QStringLiteral("5th Kyu"));
        QCOMPARE(firstGrade(english).value(QStringLiteral("id")), firstGrade(german).value(QStringLiteral("id")));
        QCOMPARE(english.value(QStringLiteral("kurzname")).toString(), QStringLiteral("Aikido"));
        QVERIFY(english.value(QStringLiteral("stand")).toString().startsWith(QLatin1String("As of")));
        QVERIFY(german.value(QStringLiteral("stand")).toString().startsWith(QLatin1String("Stand")));

        Catalog::setLanguage(Catalog::Language::English);
        const QVariantMap toho = catalog.disciplines().constLast().toMap();
        const QVariantMap kamae = toho.value(QStringLiteral("kamae")).toMap();
        const QVariantList positions = kamae.value(QStringLiteral("positionen")).toList();
        QCOMPARE(positions.at(15).toMap().value(QStringLiteral("name")).toString(), QStringLiteral("Tsuki (right foot forward)"));
        QVERIFY(kamae.value(QStringLiteral("kommentar")).toMap().value(QStringLiteral("text")).toString().startsWith(QLatin1String("1. Rei\nOne stands")));
        QVERIFY(toho.value(QStringLiteral("zulassung")).toList().constFirst().toString().startsWith(QLatin1String("Minimum age")));
        QVERIFY(catalog.glossarySource().startsWith(QLatin1String("Lexicon")));
        QVERIFY(!catalog.videos().isEmpty());
        Catalog::setLanguage(Catalog::Language::German);
        QVERIFY(catalog.glossarySource().startsWith(QLatin1String("Lexikon")));
    }

    // The data's language as the app's catalogs pick theirs: the first of the locale's languages
    // with one, English without.
    void languageOfLocale()
    {
        QCOMPARE(Catalog::languageOf(QLocale(QStringLiteral("de_CH"))), Catalog::Language::German);
        QCOMPARE(Catalog::languageOf(QLocale(QStringLiteral("en_GB"))), Catalog::Language::English);
        QCOMPARE(Catalog::languageOf(QLocale(QStringLiteral("fr_FR"))), Catalog::Language::English);
        QCOMPARE(Catalog::languageOf(QLocale::c()), Catalog::Language::English);
    }

    // dataLanguageChanged once per change of the data's language, languageChanged on every message.
    void dataLanguageOncePerChange()
    {
        QSignalSpy data(&Catalog::notifier(), &CatalogNotifier::dataLanguageChanged);
        QSignalSpy every(&Catalog::notifier(), &CatalogNotifier::languageChanged);
        const auto languageChange = [] {
            QEvent event(QEvent::LanguageChange);
            QCoreApplication::sendEvent(QCoreApplication::instance(), &event);
        };

        languageChange();
        QCOMPARE(data.count(), 0);
        Catalog::setLanguage(Catalog::Language::English);
        languageChange();
        languageChange();
        QCOMPARE(data.count(), 1);
        Catalog::setLanguage(Catalog::Language::German);
        languageChange();
        languageChange();
        QCOMPARE(data.count(), 2);
        QCOMPARE(every.count(), 5);
    }

    void missingFileFails()
    {
        Catalog catalog;
        QVERIFY(!catalog.load(QStringLiteral("/nonexistent/mitori-daten.json")));
        QVERIFY(catalog.disciplines().isEmpty());
        QVERIFY(!catalog.errorString().isEmpty());
    }

    void otherFormatFails()
    {
        QTemporaryDir dir;
        const QString path = dir.filePath(QStringLiteral("daten.json"));
        QFile file(path);
        QVERIFY(file.open(QIODevice::WriteOnly));
        file.write(R"({"format": 99, "disziplinen": [{"id": "aikido"}]})");
        file.close();
        Catalog catalog;
        QVERIFY(!catalog.load(path));
        QVERIFY(catalog.disciplines().isEmpty());
    }

    void noDisciplinesFails()
    {
        QTemporaryDir dir;
        const QString path = dir.filePath(QStringLiteral("daten.json"));
        QFile file(path);
        QVERIFY(file.open(QIODevice::WriteOnly));
        file.write(R"({"format": 1})");
        file.close();
        Catalog catalog;
        QVERIFY(!catalog.load(path));
        QVERIFY(!catalog.errorString().isEmpty());
    }
};

QTEST_GUILESS_MAIN(TstCatalog)
#include "tst_catalog.moc"
