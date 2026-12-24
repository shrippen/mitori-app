import QtQuick
import QtTest
import Mitori

// The note begun in the video player (PlayerView): what keeps it in the field and what makes it a
// note. Turning, "Next" and Back: tst_ui.qml (4u, 8b).
TestCase {
    id: test

    name: "PlayerDraft"
    when: windowShown

    property var window: null
    property var rows: []
    // The first small player of a run compiles PlayerView: the limit only tells a hang.
    readonly property int paneLoads: 20000
    // What the run had before: the cases of tst_ui.qml follow in the same process.
    property var before: ({})

    function initTestCase() {
        const component = Qt.createComponent("Mitori", "Main")
        verify(component.status === Component.Ready, component.errorString())
        window = component.createObject(null, { width: 420, height: 960 })
        window.show()
        tryVerify(() => window.pageStack.currentItem !== null)
        before = { folder: Videos.folder, discipline: Programme.discipline,
                   aikido: PracticeGrade.grade("aikido"), shinkitoho: PracticeGrade.grade("shinkitoho") }
        Videos.folder = standInVideos
        Programme.discipline = "aikido"
        PracticeGrade.setGrade("aikido", "k5")
        rows = Programme.entries("aikido", "k5").filter(r => r.kind === "entry" && r.video)
    }
    function cleanupTestCase() {
        window.destroy()
        PracticeGrade.setGrade("aikido", before.aikido)
        PracticeGrade.setGrade("shinkitoho", before.shinkitoho)
        Programme.discipline = before.discipline
        Videos.folder = before.folder
    }
    function init() {
        failOnWarning(/ReferenceError|TypeError|Binding loop/)
        removeNotes()
    }
    function cleanup() {
        window.width = 420
        window.height = 960
        while (window.pageStack.depth > 1) {
            slidIn()
            window.pageStack.pop()
        }
        slidIn()
        Programme.discipline = "aikido"
        PracticeGrade.setGrade("aikido", "k5")
        removeNotes()
    }

    function removeNotes() {
        for (const row of rows) {
            for (const n of Practice.notes(row.id)) {
                Practice.deleteNote(n.uid)
            }
        }
    }
    function noteTexts(row) {
        return Practice.notes(row.id).map(n => n.text)
    }
    function slidIn() {
        tryVerify(() => !window.pageStack.columnView.moving && window.pageStack.currentItem.enabled, 15000, "slid in")
    }
    function push(name, properties) {
        window.pageStack.push(Qt.resolvedUrl("qrc:/qt/qml/Mitori/qml/" + name + ".qml"), properties || {})
        slidIn()
        return window.pageStack.currentItem
    }
    function fieldOf(item) {
        tryVerify(() => !!findChild(item, "noteField"), 5000, "the field")
        return findChild(item, "noteField")
    }
    // The two places of the field: upright under the picture (Kino), or in the controls (no video).
    function arrangements() {
        return [{ tag: "kino", video: true }, { tag: "controls", video: false }]
    }
    function listFor(video) {
        return video ? rows : rows.map(r => Object.assign({}, r, { video: null }))
    }

    function test_add_data() {
        return arrangements()
    }
    function test_add(data) {
        const page = push("PlayerPage", { playlist: listFor(data.video), index: 0 })
        const field = fieldOf(page)
        field.text = "mit Knopf"
        findChild(page, "addNote").clicked()
        compare(noteTexts(rows[0]), ["mit Knopf"])
        compare(field.text, "")

        field.text = "mit Enter"
        field.accepted()
        compare(noteTexts(rows[0]).length, 2)
        compare(field.text, "")

        window.back()
        tryCompare(window.pageStack, "depth", 1)
        compare(noteTexts(rows[0]).length, 2, "nothing left to save")
    }

    function test_blank_makes_no_note_data() {
        return arrangements()
    }
    function test_blank_makes_no_note(data) {
        const page = push("PlayerPage", { playlist: listFor(data.video), index: 0 })
        fieldOf(page).text = "   "
        page.go(1)
        compare(page.current.id, rows[1].id)
        tryCompare(fieldOf(page), "text", "")
        compare(noteTexts(rows[0]), [])
        compare(noteTexts(rows[1]), [])

        fieldOf(page).text = "  "
        window.back()
        tryCompare(window.pageStack, "depth", 1)
        compare(noteTexts(rows[1]), [])
    }

    // Typed and erased again, or only spaces: such a draft belongs to no technique, also when the
    // player moves on while no field is built (sideways, short middle).
    function test_erased_draft_data() {
        const data = []
        for (const place of [{ tag: "sideways", width: 860, height: 420 }, { tag: "short middle", width: 360, height: 640 }]) {
            for (const left of ["", "   "]) {
                data.push({ tag: place.tag + (left ? ", spaces" : ", empty"),
                            width: place.width, height: place.height, left: left })
            }
        }
        return data
    }
    function test_erased_draft(data) {
        const page = push("PlayerPage", { playlist: rows, index: 0 })
        fieldOf(page).text = "x"
        fieldOf(page).text = data.left
        window.width = data.width
        window.height = data.height
        tryVerify(() => !findChild(page, "noteField"), 3000, "no field")
        page.go(1)
        window.width = 420
        window.height = 960
        tryVerify(() => page.upright, 3000)
        tryCompare(fieldOf(page), "text", "")
        fieldOf(page).text = "for B"
        findChild(page, "addNote").clicked()
        compare(noteTexts(rows[0]), [])
        compare(noteTexts(rows[1]), ["for B"])
    }

    // The same with the field beside the training's list.
    function test_erased_draft_in_split_data() {
        return [{ tag: "empty", left: "" }, { tag: "spaces", left: "   " }]
    }
    function test_erased_draft_in_split(data) {
        window.width = 860
        window.height = 420
        const page = push("PlayerPage", { playlist: rows, index: 0, training: true })
        tryVerify(() => page.split, 3000)
        fieldOf(page).text = "x"
        fieldOf(page).text = data.left
        page.go(1)
        tryCompare(fieldOf(page), "text", "")
        fieldOf(page).text = "for B"
        findChild(page, "addNote").clicked()
        compare(noteTexts(rows[0]), [])
        compare(noteTexts(rows[1]), ["for B"])
    }

    // Full screen from beside the list has no field: rated there, the training moves on.
    function test_erased_draft_full_screen_data() {
        return test_erased_draft_in_split_data()
    }
    function test_erased_draft_full_screen(data) {
        window.width = 860
        window.height = 420
        const page = push("PlayerPage", { playlist: rows, index: 0, training: true })
        tryVerify(() => page.split, 3000)
        fieldOf(page).text = "x"
        fieldOf(page).text = data.left
        page.big = true
        tryVerify(() => !page.split && !findChild(page, "noteField"), 3000, "full screen")
        findChild(page, "kinoRating").rated(3)
        tryVerify(() => page.current.id !== rows[0].id, 3000, "the next one")
        const next = page.current
        page.big = false
        tryVerify(() => page.split, 3000)
        tryCompare(fieldOf(page), "text", "")
        fieldOf(page).text = "for B"
        findChild(page, "addNote").clicked()
        compare(noteTexts(rows[0]), [])
        compare(noteTexts(next), ["for B"])
    }

    // Undo and redo in the next technique's field bring back nothing of the one before: what was
    // typed there was added, is saved on the way on, or was erased again.
    function test_undo_after_next_data() {
        return [
            { tag: "added", before: page => findChild(page, "addNote").clicked(), kept: ["for A"] },
            { tag: "typed", before: () => {}, kept: ["for A"] },
            { tag: "erased", before: () => Array.from("for A", () => keyClick(Qt.Key_Backspace)), kept: [] }
        ]
    }
    function test_undo_after_next(data) {
        const page = push("PlayerPage", { playlist: rows, index: 0 })
        // Typed by key: a text set from code leaves nothing to undo.
        window.requestActivate()
        fieldOf(page).forceActiveFocus()
        tryVerify(() => window.active, 5000, "active")
        // Each try anew: the first player still swaps its field.
        tryVerify(() => {
            fieldOf(page).forceActiveFocus()
            return fieldOf(page).activeFocus
        }, 5000, "focus")
        Array.from("for A", c => keyClick(c))
        compare(fieldOf(page).text, "for A")
        data.before(page)
        page.go(1)
        tryVerify(() => page.current.id === rows[1].id, 3000)
        tryCompare(fieldOf(page), "text", "")
        fieldOf(page).forceActiveFocus()
        const redo = Qt.ControlModifier | Qt.ShiftModifier
        for (const modifiers of [Qt.ControlModifier, Qt.ControlModifier, redo, redo]) {
            keyClick(Qt.Key_Z, modifiers)
            compare(fieldOf(page).text, "")
        }
        page.go(1)
        compare(noteTexts(rows[0]), data.kept)
        compare(noteTexts(rows[1]), [])
    }

    // A word the on-screen keyboard has not committed yet belongs to the technique on screen: each
    // way on saves it there and leaves the field empty.
    function test_composing_word_data() {
        return [
            { tag: "next", text: "", move: page => page.go(1) },
            { tag: "after typed text", text: "für die ", move: page => page.go(1) },
            { tag: "inside typed text", text: "für  links", at: 4, move: page => page.go(1) },
            { tag: "rating", text: "", training: true, move: page => findChild(page, "kinoRating").rated(3) },
            { tag: "add", text: "", stays: true, move: page => findChild(page, "addNote").clicked() },
            { tag: "turned, next", text: "", move: page => {
                window.width = 860
                window.height = 420
                tryVerify(() => !findChild(page, "noteField"), 3000, "no field")
                page.go(1)
                window.width = 420
                window.height = 960
                tryVerify(() => page.upright, 3000)
            } }
        ]
    }
    function test_composing_word(data) {
        const page = push("PlayerPage", { playlist: rows, index: 0, training: !!data.training })
        const field = fieldOf(page)
        field.forceActiveFocus()
        field.text = data.text
        const at = data.at ?? data.text.length
        field.cursorPosition = at
        uiCatalog.compose(field, "Hüfte")
        compare(field.preeditText, "Hüfte")

        data.move(page)
        const moved = data.stays ? rows[0] : rows[1]
        tryVerify(() => page.current.id === moved.id, 3000)
        compare(noteTexts(rows[0]), [data.text.slice(0, at) + "Hüfte" + data.text.slice(at)])
        tryCompare(fieldOf(page), "text", "")
        compare(fieldOf(page).preeditText, "")
        if (!data.stays) {
            compare(noteTexts(rows[1]), [])
        }
    }
    function test_composing_word_left() {
        const page = push("PlayerPage", { playlist: rows, index: 0 })
        const field = fieldOf(page)
        field.forceActiveFocus()
        uiCatalog.compose(field, "Hüfte")
        window.back()
        tryCompare(window.pageStack, "depth", 1)
        tryVerify(() => noteTexts(rows[0]).length === 1, 5000, "saved")
        compare(noteTexts(rows[0]), ["Hüfte"])
    }

    // A training held sideways is another arrangement (the list beside the small player): what was
    // typed upright is back after the turn, without a note.
    function test_training_turned() {
        const page = push("PlayerPage", { playlist: rows, index: 0, training: true })
        fieldOf(page).text = "im Training"
        window.width = 860
        window.height = 420
        tryVerify(() => page.split, 3000)
        wait(100)
        compare(noteTexts(rows[0]), [])

        window.width = 420
        window.height = 960
        tryVerify(() => page.upright, 3000)
        tryCompare(fieldOf(page), "text", "im Training")
        compare(noteTexts(rows[0]), [])
    }

    // The same draft in the other arrangement: a turn makes no note of what was typed beside the
    // training's list either.
    function test_training_turned_from_split() {
        window.width = 860
        window.height = 420
        const page = push("PlayerPage", { playlist: rows, index: 0, training: true })
        tryVerify(() => page.split, 3000)
        fieldOf(page).text = "quer getippt"
        window.width = 420
        window.height = 960
        tryVerify(() => page.upright, 3000)
        tryCompare(fieldOf(page), "text", "quer getippt")
        compare(noteTexts(rows[0]), [])
    }

    function test_rating_moves_on_data() {
        return [{ tag: "kino", video: true, rating: "kinoRating" }, { tag: "controls", video: false, rating: "ratingRow" }]
    }
    function test_rating_moves_on(data) {
        const list = listFor(data.video)
        const page = push("PlayerPage", { playlist: list, index: 0, training: true })
        fieldOf(page).text = "vor der Wertung"
        findChild(page, data.rating).rated(3)
        tryVerify(() => page.current.id !== rows[0].id, 3000, "the next one")
        compare(noteTexts(rows[0]), ["vor der Wertung"])
        compare(fieldOf(page).text, "")
    }

    function test_last_rating_ends_data() {
        return test_rating_moves_on_data()
    }
    function test_last_rating_ends(data) {
        const page = push("PlayerPage", { playlist: [listFor(data.video)[0]], index: 0, training: true })
        fieldOf(page).text = "zum Schluss"
        findChild(page, data.rating).rated(3)
        tryVerify(() => window.pageStack.currentItem !== page, 3000, "the training's end")
        tryVerify(() => noteTexts(rows[0]).length === 1, 5000, "saved")
        compare(noteTexts(rows[0]), ["zum Schluss"])
    }

    function test_full_screen() {
        const page = push("PlayerPage", { playlist: rows, index: 0 })
        fieldOf(page).text = "vor dem Vollbild"
        page.big = true
        tryVerify(() => !page.upright, 3000)
        wait(100)
        compare(noteTexts(rows[0]), [])
        page.big = false
        window.width = 420
        window.height = 960
        tryVerify(() => page.upright, 3000)
        tryCompare(fieldOf(page), "text", "vor dem Vollbild")
        compare(noteTexts(rows[0]), [])
    }

    function test_notes_page_over_player_data() {
        return arrangements()
    }
    function test_notes_page_over_player(data) {
        const page = push("PlayerPage", { playlist: listFor(data.video), index: 0 })
        fieldOf(page).text = "bleibt im Feld"
        push("NotesPage", { entry: rows[0] })
        compare(noteTexts(rows[0]), [])
        window.back()
        tryVerify(() => window.pageStack.currentItem === page, 3000)
        compare(fieldOf(page).text, "bleibt im Feld")
        compare(noteTexts(rows[0]), [])
    }

    // Closing the window saves nothing by itself; its end (with the app's) does.
    function test_window_closed_data() {
        return arrangements()
    }
    function test_window_closed(data) {
        const component = Qt.createComponent("Mitori", "Main")
        const other = component.createObject(null, { width: 420, height: 960 })
        other.show()
        tryVerify(() => other.pageStack.currentItem !== null)
        other.pageStack.push(Qt.resolvedUrl("qrc:/qt/qml/Mitori/qml/PlayerPage.qml"),
                             { playlist: listFor(data.video), index: 0 })
        fieldOf(other.pageStack.currentItem).text = "beim Schließen"
        other.close()
        tryCompare(other, "visible", false)
        other.destroy()
        tryVerify(() => noteTexts(rows[0]).length === 1, 5000, "saved")
        compare(noteTexts(rows[0]), ["beim Schließen"])
    }

    // The small player beside the programme's list.
    function pane() {
        window.width = 1280
        window.height = 800
        const page = push("ProgrammePage")
        tryVerify(() => page.split && page.player, paneLoads)
        return page
    }

    // Full screen is another player on top. The small one keeps its begun note, unless the window
    // gets narrow for it and the pane goes (then it is saved): the text is there once.
    function test_pane_full_screen() {
        const page = pane()
        fieldOf(page.player).text = "neben der Liste"
        findChild(page, "rightPane").openBig()
        tryVerify(() => window.pageStack.currentItem !== page, 3000, "full screen")
        slidIn()
        window.pageStack.currentItem.leave()
        window.width = 1280
        window.height = 800
        tryVerify(() => window.pageStack.currentItem === page && page.player, paneLoads)
        const kept = () => noteTexts(rows[0]).concat([fieldOf(page.player).text].filter(t => t !== ""))
        tryVerify(() => kept().length === 1, 5000, kept().join(", "))
        compare(kept(), ["neben der Liste"])
    }

    function test_pane_gone() {
        const page = pane()
        fieldOf(page.player).text = "das Fenster wird schmal"
        window.width = 420
        tryVerify(() => !page.split && !page.player, 5000)
        tryVerify(() => noteTexts(rows[0]).length === 1, 5000, "saved")
        compare(noteTexts(rows[0]), ["das Fenster wird schmal"])
    }

    // Another programme's list in the pane: another technique.
    function test_pane_other_list() {
        const page = pane()
        fieldOf(page.player).text = "vor dem Programmwechsel"
        PracticeGrade.setGrade("shinkitoho", "chuden")
        Programme.discipline = "shinkitoho"
        tryVerify(() => page.player && page.player.current.id !== rows[0].id, 5000)
        compare(noteTexts(rows[0]), ["vor dem Programmwechsel"])
        compare(fieldOf(page.player).text, "")
    }
}
