import QtQuick
import QtTest
import Mitori

// A technique no longer in the programme (a newer catalogue): every page puts the same words in its
// place, and they follow the language. Run by ctest look_gone and look_gone_shinki, each a process of
// its own: a change of language stays for the rest of a run.
TestCase {
    id: test

    name: "Gone"
    when: windowShown

    readonly property string gone: "gone-from-catalogue"
    readonly property string english: "Technique no longer in the programme"
    readonly property string german: "Technik nicht mehr im Programm"
    // A technique of a Lernpaket this device never had.
    readonly property string away: "lern/never-here/irimi"
    readonly property string awayEnglish: "Package not on this device"
    readonly property string awayGerman: "Lernpaket nicht auf diesem Gerät"
    property var window: null
    property string course: ""
    property string entry: ""

    function initTestCase() {
        Appearance.setLanguage(Appearance.Language.English)
        const component = Qt.createComponent("Mitori", "Main")
        verify(component.status === Component.Ready, component.errorString())
        window = component.createObject(null, { width: 420, height: 900 })
        window.show()
        tryVerify(() => window.pageStack.currentItem !== null)
        course = Courses.create("Alter Lehrgang", "2030-02-05", "2030-02-06", "", "")
        verify(Courses.addEntry(course, "Form"))
        entry = Courses.entries(course)[0].uid
        verify(Courses.linkTechnique(entry, gone))
        verify(Practice.addNote(gone, "Kreis weiter"))
    }
    function cleanupTestCase() {
        for (const n of Practice.notes(gone)) {
            Practice.deleteNote(n.uid)
        }
        Courses.remove(course)
        window.destroy()
    }

    function slidIn() {
        tryVerify(() => !window.pageStack.columnView.moving && window.pageStack.currentItem.enabled, 15000, "the page has slid in")
    }
    function push(name, properties) {
        window.pageStack.push(Qt.resolvedUrl("qrc:/qt/qml/Mitori/qml/" + name + ".qml"), properties || {})
        slidIn()
        return window.pageStack.currentItem
    }
    function popPage() {
        slidIn()
        window.pageStack.pop()
        slidIn()
    }
    function allNamed(item, name) {
        let found = item.objectName === name ? [item] : []
        for (const child of item.children) {
            found = found.concat(allNamed(child, name))
        }
        return found
    }

    // The page just opened shows the technique's notes under the stand-in's title.
    function opened() {
        tryVerify(() => window.pageStack.currentItem.entry !== undefined && window.pageStack.currentItem.entry.id === gone)
        compare(window.pageStack.currentItem.entry.title, english)
        popPage()
    }

    function test_language_gone_technique() {
        const book = push("CoursePage", { uid: course })
        const picker = push("TechniquePickerPage", { course: course, entryUid: entry })
        const search = push("SearchPage")
        findChild(search, "searchField").text = "kreis weiter"
        tryVerify(() => findChild(search, "noteResult") !== null, 2000)

        const says = words => {
            tryVerify(() => allNamed(book, "entryTechnique").some(c => c.text === "↗ " + words))
            tryVerify(() => allNamed(picker, "linkedTechnique").some(r => r.text === words))
            tryVerify(() => findChild(search, "noteResult").subtitle.indexOf(words + " · ") === 0, 2000,
                      findChild(search, "noteResult").subtitle)
        }
        says(english)
        Appearance.setLanguage(Appearance.Language.German)
        says(german)
        Appearance.setLanguage(Appearance.Language.English)
        says(english)

        // The chip and All notes open the technique's notes under the same words.
        popPage()
        popPage()
        allNamed(book, "entryTechnique")[0].clicked()
        opened()
        const all = push("AllNotesPage")
        all.open(all.shown.find(n => n.entry === gone))
        opened()
        popPage()
        popPage()
    }

    // The search's headings and hints follow the language while the hits show (SearchPage); here, not
    // in tst_searchrows.qml, as the language stays for the rest of a run.
    function test_search_headings() {
        for (let i = 0; i <= 50; i++) {
            verify(Practice.addNote(gone, "zqx " + i))
        }
        const search = push("SearchPage")
        search.query = "zqx"
        const texts = () => search.rows.map(r => r.section + (r.kind === "hint" ? ": " + r.data.text : ""))
        const says = (heading, hint) => tryVerify(() => texts()[0] === heading && texts()[50] === heading + ": " + hint,
                                                  2000, texts()[0] + " / " + texts()[50])
        says("Notes", "More than 50 notes found. Add a word to narrow the search.")
        Appearance.setLanguage(Appearance.Language.German)
        says("Notizen", "Mehr als 50 Notizen gefunden. Ein weiteres Wort grenzt die Suche ein.")
        Appearance.setLanguage(Appearance.Language.English)
        says("Notes", "More than 50 notes found. Add a word to narrow the search.")
        popPage()
    }

    // A conflict's heading names its technique, one no longer there by the same words, one of a
    // package that is not here by its own.
    function test_conflict_gone_technique() {
        const known = Programme.entries("aikido", "k5").find(r => r.kind === "entry").id
        verify(uiCatalog.setNoteConflicts([gone, known, away]))
        const page = push("ConflictsPage")
        const titles = () => allNamed(page, "conflictTitle").map(t => t.text)

        tryCompare(allNamed(page, "conflictTitle"), "length", 3)
        compare(titles(), ["Note · " + english, "Note · " + Programme.techniqueLabel(known), "Note · " + awayEnglish])
        Appearance.setLanguage(Appearance.Language.German)
        tryCompare(allNamed(page, "conflictTitle")[0], "text", "Notiz · " + german)
        compare(titles()[1], "Notiz · " + Programme.techniqueLabel(known))
        compare(titles()[2], "Notiz · " + awayGerman)

        Appearance.setLanguage(Appearance.Language.English)
        popPage()
        verify(uiCatalog.setNoteConflicts([]))
    }
}
