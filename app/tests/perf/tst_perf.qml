import QtQuick
import QtTest
import org.kde.kirigami as Kirigami
import Mitori
import "../qml"

// How long the pages take with five years of use (tst_perf.cpp). "PERF <name> <ms> cpu <ms> budget
// <ms>" for the record. Budgets hold CPU time: the time on the wall also counts who else runs (Player
// 5597 ms with 40 busy processes, 1312 ms CPU), and says nothing about the page.
PageCase {
    id: test

    name: "Perf"
    startLimit: 10000

    // Each case its own budget, ms CPU in a release build: 1.5 times the most measured alone (here
    // and on the GitHub runner), 1.3 times the most with 40 busy processes on 24 threads (35 runs;
    // the cases #104, #105 and the Today page's made faster: 12 busy processes, 5 runs);
    // a frame (16) at least. A debug build has four times as much. A case without a budget fails;
    // one over it runs once more (check()).
    // Snappy is a tap saved within a frame and a page or list drawn within about 200 ms, on the
    // GitHub runner. Above that today, to be made faster, not the budget looser: "slow".
    readonly property var budgets: ({
        "start menu": 1000,                 // slow: cold start, first QML types
        "TodayPage": 360,
        "StatsPage": 300,
        "YearsPage": 550,                   // slow: five years of calendar
        "AllNotesPage": 450,                // slow
        "TechniqueMapPage": 250,
        "SearchPage": 250,
        "CoursesPage": 90,
        "NotebooksPage": 80,
        "GradesPage": 350,
        "SettingsPage": 70,
        "BackupPage": 170,
        "VideosPage": 130,
        "AppearancePage": 600,
        "ExamPage": 180,
        "Programme aikido": 400,
        "Programme daitoryu": 450,
        "Programme shinkitoho": 350,
        "Programme scroll": 60,             // two passes down and up over the longest list (runner 40)
        "Programme tablet": 750,            // slow: list, page and small player
        "Player first": 500,                // the decoders probed after the start (#105)
        "Programme.entries": 16,
        "Practice.load": 90,                // the start reads the whole log (155 with two queries)
        "Practice.due": 16,
        "Practice.counts": 16,
        "Practice.searchNotes": 16,
        "Practice.practisedPerDay": 16,
        "Practice.practisedInYear": 16,
        "Programme.suggest, 500 words": 110,
        "Search": 400,
        "Search “k”": 160,                  // a query until its list is drawn
        "Search “ko”": 180,
        "Search “kot”": 200,
        "Search “kote”": 100,
        "Programme": 450,
        "Player over programme": 650,
        "Practice.rate": 20,
        "Practice.addNote": 60,             // slow: a tap
        "Stats again": 300,
        "Years over stats": 900,            // slow: see YearsPage
        "Today over years": 390,
        "Player over stats": 550,           // slow
        "Practice.rate under stats": 50     // slow: a tap
    })
    readonly property int debugFactor: perfClock.debugBuild() ? 4 : 1
    // A query until its list is drawn: SearchPage's typing pause (100 ms) is not in it.
    readonly property int listDrawn: 500
    property var times: []
    // Rows built when scrolling over what was scrolled before: the pool (reuseItems) serves them.
    readonly property int maxNewRows: 10

    // The start is a case of its own, with its budget.
    function openWindow() {
        const component = mainComponent()
        check("start menu", () => {
            window = showMain(component)
            waitForRendering(window.contentItem)
        })
    }

    function setUp() {
        // The video decoders, tried in the background after the start: not in a page's time.
        tryVerify(() => Videos.decodersReady, 15000, "the video decoders are tried")
    }

    function tearDown() {
        console.log("PERF slowest " + times.sort((a, b) => b.ms - a.ms).slice(0, 5).map(t => t.name + " " + t.ms).join(", "))
    }

    // A failed budget must not leave its page in the stack (it would slow what comes next).
    function cleanup() {
        while (window.pageStack.depth > 1) {
            startPop()
        }
        wait(50)
    }

    // One run of a case: ms CPU and on the wall. A collection of what earlier cases left is not
    // this case's (Stats again: up to 1276 ms CPU without the gc(), 676 with it).
    function measure(run) {
        gc()
        const wall = Date.now()
        const cpu = perfClock.cpuMs()
        run()
        return { wall: Date.now() - wall, cpu: perfClock.cpuMs() - cpu }
    }

    // A case over its budget runs once more after `again` (when given): a busy machine can double
    // one case's CPU time for a moment (Programme aikido 435 ms, median 202), not two in a row.
    function check(name, run, again) {
        const budget = budgets[name] * debugFactor
        verify(!isNaN(budget), "no budget for " + name)
        let took = measure(run)
        if (took.cpu > budget && again) {
            console.log("PERF " + name + " " + took.wall + " cpu " + took.cpu + " budget " + budget + ": once more")
            again()
            took = measure(run)
        }
        console.log("PERF " + name + " " + took.wall + " cpu " + took.cpu + " budget " + budget)
        times.push({ name: name, ms: took.cpu })
        verify(took.cpu <= budget, name + " took " + took.cpu + " ms CPU, budget " + budget)
    }

    // A page from the push until it is drawn; once more after a pop when over budget.
    function page(name, file, properties) {
        check(name, () => pushDrawn(file, properties), back)
        const shown = window.pageStack.currentItem
        wait(350)   // the slide, not part of the time
        // What a page makes after it is drawn (TodayPage's rows), not in the next case's time.
        tryVerify(() => shown.built !== false, 5000)
        return shown
    }

    // The first player of the run, once: Qt probes the decoders only then (a second is no retry).
    function firstPlayer(name, properties) {
        check(name, () => pushDrawn("PlayerPage", properties))
        wait(350)
    }

    // Without push()'s waits: the time ends when the page is drawn.
    function pushDrawn(file, properties) {
        window.pageStack.push(Qt.resolvedUrl(pages + file + ".qml"), properties || {})
        waitForRendering(window.contentItem)
    }

    // Not popPage(): the budgets were measured without waiting for the slide's end (StatsPage
    // took twice the CPU time with it).
    function back() {
        startPop()
        wait(50)
    }

    function call(name, f) {
        let result
        check(name, () => { result = f() }, () => {})
        return result
    }

    function test_1_pages() {
        for (const name of ["TodayPage", "StatsPage", "YearsPage", "AllNotesPage", "TechniqueMapPage", "SearchPage",
                            "CoursesPage", "NotebooksPage", "GradesPage", "SettingsPage", "BackupPage", "VideosPage", "AppearancePage", "ExamPage"]) {
            page(name, name)
            back()
        }
    }

    function test_2_programmes() {
        for (const discipline of ["aikido", "daitoryu", "shinkitoho"]) {
            Programme.discipline = discipline
            page("Programme " + discipline, "ProgrammePage")
            back()
        }
        Programme.discipline = "aikido"
    }

    // The rows a list holds now: a delegate's own item, or what its Loader built (before the fix).
    function rowItems(list) {
        return Array.from(list.contentItem.children).filter(c => c.modelData !== undefined).map(c => c.item || c)
    }

    // Scrolling the longest list from the top down and up, twice. A row item built for each step
    // (a Loader changing its Component) makes it slow: the second pass must make next to none.
    function test_2b_scroll() {
        let longest = "aikido"
        let grade = ""
        let most = 0
        for (const discipline of ["aikido", "daitoryu", "shinkitoho"]) {
            for (const g of Programme.grades(discipline)) {
                const n = Programme.entries(discipline, g.id).length
                if (n > most) {
                    most = n
                    longest = discipline
                    grade = g.id
                }
            }
        }
        Programme.discipline = longest
        const shown = page("Programme", "ProgrammePage", { grade: grade })
        const list = findChild(shown, "programmeList")
        verify(list.count > 50, "a long list: " + list.count)

        const seen = []
        const pass = () => {
            const step = list.height / 3
            const bottom = list.contentHeight - list.height
            for (let y = 0; y < bottom; y += step) {
                list.contentY = y
                list.forceLayout()
                rowItems(list).forEach(r => { if (seen.indexOf(r) < 0) { seen.push(r) } })
            }
            for (let y = bottom; y > 0; y -= step) {
                list.contentY = y
                list.forceLayout()
                rowItems(list).forEach(r => { if (seen.indexOf(r) < 0) { seen.push(r) } })
            }
            list.contentY = 0
        }
        pass()
        const afterFirst = seen.length
        check("Programme scroll", () => { pass(); pass() }, pass)
        console.log("PERF scroll row items " + afterFirst + " then " + (seen.length - afterFirst) + " more")
        verify(seen.length - afterFirst <= maxNewRows, (seen.length - afterFirst) + " row items built while scrolling again")
        back()
        Programme.discipline = "aikido"
    }

    // Beside the list on a tablet the page has the small player too.
    function test_3_tablet() {
        window.width = 1280
        window.height = 800
        wait(200)
        page("Programme tablet", "ProgrammePage")
        back()
        window.width = 420
        window.height = 800
        wait(200)
    }

    function test_4_player() {
        const rows = Programme.entries("aikido", "k5").filter(r => r.kind === "entry")
        firstPlayer("Player first", { playlist: rows, index: 0 })
        back()
    }

    function test_5_calls() {
        const rows = Programme.entries("aikido", "k5").filter(r => r.kind === "entry")
        call("Programme.entries", () => Programme.entries("aikido", "k5"))
        call("Practice.load", () => perfClock.loadPractice())
        call("Practice.due", () => Practice.due(rows))
        call("Practice.counts", () => Practice.counts(rows.map(r => r.id)))
        call("Practice.searchNotes", () => Practice.searchNotes("Hüfte"))
        call("Practice.practisedPerDay", () => Practice.practisedPerDay(84))
        call("Practice.practisedInYear", () => Practice.practisedInYear(new Date().getFullYear(), "aikido"))
    }

    // A long note in the technique picker: it asks on the UI thread.
    function test_5b_suggest_long_note() {
        const sentence = "Heute Ikkyo aus Katate-dori geübt, dann die Hüfte tief. Danach Kote-gaeshi, langsam und sauber! "
        const words = sentence.trim().split(" ").length
        const text = sentence.repeat(Math.ceil(500 / words))
        call("Programme.suggest, 500 words", () => Programme.suggest(text))
    }

    // One keystroke in the search, after the typing pause: the query until its list is drawn.
    function test_6_search_typing() {
        const search = page("Search", "SearchPage")
        let previous = ""
        for (const text of ["k", "ko", "kot", "kote"]) {
            const type = shown => () => {
                search.query = shown
                waitForRendering(window.contentItem, listDrawn)   // false when the picture stays
            }
            check("Search “" + text + "”", type(text), type(previous))
            previous = text
        }
        back()
    }

    // The save that everyone does: a rating with the list and the player open (Practice.changed).
    function test_7_rate() {
        const rows = Programme.entries("aikido", "k5").filter(r => r.kind === "entry")
        page("Programme", "ProgrammePage")
        page("Player over programme", "PlayerPage", { playlist: rows, index: 0 })
        call("Practice.rate", () => Practice.rate(rows[0].id, 3))
        call("Practice.addNote", () => Practice.addNote(rows[0].id, "Noch einmal"))
    }

    // The same with the statistics: the pages that count everything, under the player.
    function test_8_rate_over_stats() {
        const rows = Programme.entries("aikido", "k5").filter(r => r.kind === "entry")
        page("Stats again", "StatsPage")
        page("Years over stats", "YearsPage")
        page("Today over years", "TodayPage")
        page("Player over stats", "PlayerPage", { playlist: rows, index: 0 })
        call("Practice.rate under stats", () => Practice.rate(rows[0].id, 2))
    }
}
