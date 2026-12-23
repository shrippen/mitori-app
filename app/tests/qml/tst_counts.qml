import QtQuick
import QtTest
import Mitori

// Numbers the start menu and its pages both show: the split of the due techniques, the practice
// days of the last 30, the average of an exam round.
TestCase {
    id: test

    name: "Counts"
    when: windowShown

    property var window: null
    // What a case changes, put back after it: the cases of tst_ui.qml run in the same process.
    property string discipline
    property string grade

    function initTestCase() {
        const component = Qt.createComponent("Mitori", "Main")
        verify(component.status === Component.Ready, component.errorString())
        window = component.createObject(null, { width: 420, height: 800 })
        window.show()
        tryVerify(() => window.pageStack.currentItem !== null)
    }
    function cleanupTestCase() {
        window.destroy()
    }
    function init() {
        discipline = Programme.discipline
        grade = PracticeGrade.grade("aikido")
    }
    function cleanup() {
        Programme.discipline = discipline
        PracticeGrade.setGrade("aikido", grade)
        uiCatalog.setLocale("")
        verify(uiCatalog.forgetPast(Practice))
    }

    function push(name) {
        window.pageStack.push(Qt.resolvedUrl("qrc:/qt/qml/Mitori/qml/" + name + ".qml"))
        return window.pageStack.currentItem
    }

    // Entries of Aikido 5. Kyu not rated today: a past rating decides whether they are due.
    function unrated(count) {
        const rows = Programme.entries("aikido", "k5").filter(r => r.kind === "entry" && !Practice.ratedToday(r.id))
        verify(rows.length >= count)
        return rows.slice(0, count).map(r => r.id)
    }

    function test_due_split() {
        Programme.discipline = "aikido"
        PracticeGrade.setGrade("aikido", "k5")
        const ids = unrated(3)
        verify(uiCatalog.ratePast(Practice, ids[0], 1, 10))
        verify(uiCatalog.ratePast(Practice, ids[1], 2, 10))
        verify(uiCatalog.ratePast(Practice, ids[2], 3, 60))

        const page = push("TodayPage")
        compare(page.unsure, 2)
        compare(page.longAgo, 1)
        compare(page.fresh, page.due.filter(r => r.level === 0).length)
        compare(page.unsure + page.longAgo + page.fresh, page.due.length)
        // The start menu counts the same.
        tryVerify(() => StartBoard.ready && StartBoard.tiles.today.due === page.due.length)
        compare(StartBoard.tiles.today.unsure, page.unsure)
        compare(StartBoard.tiles.today.fresh, page.fresh)

        // Practised today: not due, the split follows. Written as test data, so cleanup() takes it out.
        verify(uiCatalog.ratePast(Practice, ids[0], 2, 0))
        compare(page.unsure, 1)
        window.pageStack.pop()
    }

    function test_last_30_days() {
        const ids = unrated(2)
        const page = push("StatsPage")
        const days = page.last30.days
        const techniques = page.last30.techniques

        verify(uiCatalog.ratePast(Practice, ids[0], 2, 29))     // the first of the 30 days
        verify(uiCatalog.ratePast(Practice, ids[1], 2, 30))     // the day before
        compare(page.last30.days, days + 1)
        compare(page.last30.techniques, techniques + 1)
        // The board runs after a pause: its first cell (29 days back) tells the new run from the last.
        tryVerify(() => StartBoard.ready && StartBoard.tiles.stats.cells[0] === 1)
        compare(StartBoard.tiles.stats.days, page.last30.days)
        compare(StartBoard.tiles.stats.techniques, page.last30.techniques)
        window.pageStack.pop()
    }

    // One decimal everywhere, with the language's separator.
    function test_average_text_data() {
        return [{ tag: "English", locale: "en", whole: "3.0", part: "2.3" },
                { tag: "German", locale: "de", whole: "3,0", part: "2,3" }]
    }
    function test_average_text(data) {
        uiCatalog.setLocale(data.locale)
        for (const name of ["StatsPage", "ExamPage"]) {
            const page = push(name)
            compare(page.averageText(3), data.whole, name)
            compare(page.averageText(2.34), data.part, name)
            window.pageStack.pop()
        }
    }
}
