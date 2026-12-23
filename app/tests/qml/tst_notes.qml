import QtQuick
import QtTest
import Mitori

// Notes and course entries: a note without text is named by what it holds, in every list; the
// pages by day ask before a begun text goes.
TestCase {
    id: test

    name: "Notes"
    when: windowShown

    property var window: null
    property string course: ""
    readonly property var entry: Programme.entries("aikido", "k5").find(r => r.kind === "entry")

    function initTestCase() {
        const component = Qt.createComponent("Mitori", "Main")
        verify(component.status === Component.Ready, component.errorString())
        window = component.createObject(null, { width: 420, height: 900 })
        window.show()
        tryVerify(() => window.pageStack.currentItem !== null)
        Programme.discipline = "aikido"
        PracticeGrade.setGrade("aikido", "k5")
        removeNotes()
        course = Courses.create("Namenlehrgang", "2030-01-05", "2030-01-06", "", "")
        verify(course)
        for (const media of ["ohne-text.jpg", "ohne-text.m4a"]) {
            verify(Practice.addNote(entry.id, "", media))
            verify(Courses.addEntry(course, "", media))
        }
    }
    function cleanupTestCase() {
        removeNotes()
        Courses.remove(course)
        window.destroy()
    }
    function cleanup() {
        while (window.pageStack.depth > 1) {
            slidIn()
            window.pageStack.pop()
        }
        slidIn()
    }

    function removeNotes() {
        for (const n of Practice.notes(entry.id)) {
            Practice.deleteNote(n.uid)
        }
    }
    function slidIn() {
        tryVerify(() => !window.pageStack.columnView.moving && window.pageStack.currentItem.enabled, 15000, "the page has slid in")
    }
    function push(name, properties) {
        window.pageStack.push(Qt.resolvedUrl("qrc:/qt/qml/Mitori/qml/" + name + ".qml"), properties || {})
        slidIn()
        return window.pageStack.currentItem
    }
    function allNamed(item, name) {
        let found = item.objectName === name ? [item] : []
        for (const child of item.children) {
            found = found.concat(allNamed(child, name))
        }
        return found
    }
    function texts(page, name) {
        return allNamed(page, name).map(l => l.text).sort()
    }

    function test_names_on_technique() {
        const page = push("NotesPage", { entry: entry })
        compare(texts(page, "note"), ["Photo", "Voice note"])
        compare(texts(page, "dayName"), ["Today"])
    }

    function test_names_in_notebook() {
        const page = push("CoursePage", { uid: course })
        const labels = allNamed(page, "courseEntry")
        compare(labels.map(l => l.Accessible.name).sort(), ["Photo", "Voice note"])
        for (const l of labels) {
            const time = l.modelData.created.toLocaleTimeString(Qt.locale(), Locale.ShortFormat)
            compare(l.text, time + "  " + l.Accessible.name)
        }
    }

    function test_names_of_linked_entries() {
        for (const e of Courses.entries(course)) {
            verify(Courses.linkTechnique(e.uid, entry.id))
        }
        const page = push("NotesPage", { entry: entry })
        compare(texts(page, "courseNote"), ["Photo", "Voice note"])
    }

    function test_names_in_all_notes() {
        const page = push("AllNotesPage")
        page.filter = ""
        const list = findChild(page, "notesList")
        // The line is the label under the title (the delegate's Accessible.name holds the text only).
        const shown = () => allNamed(list.contentItem, "note").reduce((all, n) => all.concat(Array.from(n.children).map(c => c.text)), [])
        tryVerify(() => shown().includes("Photo") && shown().includes("Voice note"), 5000, shown().join(", "))
    }

    Component {
        id: noteRow

        NoteRow { width: 400 }
    }
    function test_names_in_note_row() {
        const row = createTemporaryObject(noteRow, window.contentItem, { entry: entry })
        const noted = findChild(row, "notedToday")
        for (const word of ["Photo", "Voice note"]) {
            verify(noted.text.indexOf(word) >= 0, noted.text)
        }
    }

    Component {
        id: body

        TechniqueBody { width: 400 }
    }
    function test_name_in_sheet_data() {
        return [{ tag: "photo", media: "letzte.jpg", word: "Photo" }, { tag: "voice", media: "letzte.m4a", word: "Voice note" }]
    }
    function test_name_in_sheet(row) {
        verify(Practice.addNote(entry.id, "", row.media))
        const sheet = createTemporaryObject(body, window.contentItem, { entry: entry })
        const last = findChild(sheet, "sheetLastNote")
        verify(last.text.endsWith(": " + row.word), last.text)
        verify(Practice.deleteNote(Practice.notes(entry.id).find(n => n.media === row.media).uid))
    }

    Component {
        id: dayList

        DayList {
            width: 400
            dayName: day => day.getDate()
            delegate: DayNote {
                hint: ""
            }
        }
    }
    function test_days_order_data() {
        return [{ tag: "as written", order: DayList.Order.Written, days: ["5", "6"], lines: ["a", "b", "c"] },
                { tag: "newest first", order: DayList.Order.NewestFirst, days: ["6", "5"], lines: ["c", "a", "b"] }]
    }
    // Days in either order; within a day always as written.
    function test_days_order(row) {
        const note = (day, text) => ({ created: new Date(2030, 0, day, 12), text: text })
        const list = createTemporaryObject(dayList, window.contentItem,
                                           { items: [note(5, "a"), note(5, "b"), note(6, "c")], order: row.order })
        compare(allNamed(list, "dayName").map(l => l.text), row.days)
        compare(allNamed(list, "note").map(l => l.text), row.lines)
    }

    function test_leaving_asks_data() {
        return [{ tag: "NotesPage", field: "compose", dialog: "Save the note?" },
                { tag: "CoursePage", field: "courseCompose", dialog: "Save the entry?" }]
    }
    function test_leaving_asks(row) {
        const page = push(row.tag, row.tag === "NotesPage" ? { entry: entry } : { uid: course })
        const field = findChild(page, row.field)
        field.text = "  angefangen "
        window.pageStack.goBack()
        tryVerify(() => page.leaveAsk.opened)
        compare(page.leaveAsk.title, row.dialog)
        compare(findChild(page.leaveAsk.contentItem, "leaveText").text, "“angefangen” is not saved yet.")
        mouseClick(findChild(page.leaveAsk.contentItem, "leaveDiscard"))
        tryVerify(() => window.pageStack.currentItem !== page, 3000, "discarded")
    }

    // A save that fails leaves the typed text, and a photo that found no note goes again.
    function test_compose_failed_save_data() {
        return [{ tag: "NotesPage", field: "compose", media: "noteMedia", fail: page => page.entry = { id: "" } },
                { tag: "CoursePage", field: "courseCompose", media: "courseMedia", fail: page => page.uid = "gone" }]
    }
    function test_compose_failed_save(row) {
        const page = push(row.tag, row.tag === "NotesPage" ? { entry: entry } : { uid: course })
        const field = findChild(page, row.field)
        const name = Media.importPhoto("file://" + testMediaDir + "/foto.png")
        verify(Media.exists(name))

        // Without the wait of an event loop turn: a notebook that is gone leaves on the next one.
        row.fail(page)
        field.text = "bleibt stehen"
        field.accepted()
        compare(field.text, "bleibt stehen")
        findChild(page.footer, row.media).attached(name)
        compare(field.text, "bleibt stehen")
        verify(!Media.exists(name), "the photo is discarded")
        field.clear()
    }
}
