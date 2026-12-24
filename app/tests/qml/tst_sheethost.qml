import QtQuick
import QtTest
import Mitori

// The technique sheet opens notes, comment and player itself, from the page it is given: over every
// page and, but for the player, beside the two lists. (The videos page: Ui, test_9_search_sheet_code.)
PageCase {
    id: test

    name: "SheetHost"
    startWidth: 1280

    property var realFolder: null
    readonly property var entry: Programme.entries("aikido", "k5").find(r => r.kind === "entry")

    function setUp() {
        Programme.discipline = "aikido"
        PracticeGrade.setGrade("aikido", "k5")
        realFolder = Videos.folder
    }
    function cleanup() {
        popAll()
        Videos.folder = realFolder
        window.width = 1280
    }

    // The two buttons open the technique's own pages, and lead back.
    function opensPages(sheet, body, show) {
        for (const [button, name] of [["sheetNotesButton", "NotesPage"], ["sheetCommentButton", "CommentPage"]]) {
            show()
            findChild(body, button).clicked()
            tryVerify(() => String(window.pageStack.currentItem).startsWith(name), 5000, name)
            compare(window.pageStack.currentItem.entry.id, test.entry.id)
            tryVerify(() => !sheet || !sheet.visible, 5000, "the sheet has closed")
            popPage()
        }
    }

    function test_over_a_page_data() {
        return [{ tag: "ProgrammePage", plays: TechniqueBody.Plays.InHost },
                { tag: "TechniqueMapPage", plays: TechniqueBody.Plays.InPlayer },
                { tag: "SearchPage", plays: TechniqueBody.Plays.InPlayer },
                { tag: "TodayPage", plays: TechniqueBody.Plays.InPlayer },
                { tag: "LessonPackagePage", plays: TechniqueBody.Plays.InPlayer, properties: { uid: "none" } }]
    }
    function test_over_a_page(row) {
        const page = push(row.tag, row.properties)
        if (row.tag === "TodayPage") {
            page.openSheet(test.entry)
        }
        const sheet = findChild(page, "techniqueSheet")
        compare(sheet.plays, row.plays)
        opensPages(sheet, sheet.contentItem, () => sheet.show(test.entry))
    }

    // "Watch video" with a stand-in for the file: the player opens on the technique. On a phone the
    // programme, which plays itself, opens it too.
    function test_watch_video_data() {
        return test_over_a_page_data()
    }
    function test_watch_video(row) {
        Videos.folder = standInVideos
        window.width = 420
        const page = push(row.tag, row.properties)
        if (row.tag === "TodayPage") {
            page.openSheet(test.entry)
        }
        const sheet = findChild(page, "techniqueSheet")
        sheet.show(test.entry)
        const button = findChild(sheet.contentItem, "sheetPlay")
        tryVerify(() => button.visible, 5000, "its video is on the device")
        button.clicked()
        tryVerify(() => String(window.pageStack.currentItem).startsWith("PlayerPage"), 5000, "the player")
        const player = window.pageStack.currentItem
        compare(player.playlist[player.index].id, test.entry.id)
        tryVerify(() => !sheet.visible, 5000, "the sheet has closed")
    }

    function test_beside_a_list_data() {
        return [{ tag: "ProgrammePage" }, { tag: "TechniqueMapPage" }]
    }
    function test_beside_a_list(row) {
        const page = push(row.tag)
        // The programme shows a chosen technique beside the list, the map the tapped place's.
        if (row.tag === "ProgrammePage") {
            page.open(test.entry)
        } else {
            page.paneEntry = test.entry
        }
        tryVerify(() => findChild(page, "paneSheet") && findChild(page, "paneSheet").entry.id === test.entry.id)
        opensPages(null, findChild(page, "paneSheet"), () => {})
    }
}
