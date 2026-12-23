import QtQuick
import QtTest
import Mitori

// The way through the app with the keys alone: few stops to the player beside the list, and the
// focus back where it was after a page has gone.
TestCase {
    id: test

    name: "Keyboard"
    when: windowShown

    property var window: null

    function initTestCase() {
        const component = Qt.createComponent("Mitori", "Main")
        verify(component.status === Component.Ready, component.errorString())
        window = component.createObject(null, { width: 1280, height: 800 })
        window.show()
        tryVerify(() => window.pageStack.currentItem !== null)
        window.requestActivate()
        tryVerify(() => window.active)
    }
    function cleanupTestCase() {
        window.destroy()
    }
    function cleanup() {
        while (window.pageStack.depth > 1) {
            slidIn()
            window.pageStack.pop()
        }
    }

    function slidIn() {
        const page = window.pageStack.currentItem
        tryVerify(() => !window.pageStack.columnView.moving && page.enabled
                        && Math.abs(page.mapToItem(window.contentItem, 0, 0).x) < 1, 15000, "the page has slid in")
    }
    function push(name) {
        window.pageStack.push(Qt.resolvedUrl("qrc:/qt/qml/Mitori/qml/" + name + ".qml"))
        slidIn()
        return window.pageStack.currentItem
    }
    function inside(item, ancestor) {
        for (let p = item; p; p = p.parent) {
            if (p === ancestor) {
                return true
            }
        }
        return false
    }
    // Not compare(): on a difference it walks through both items.
    function focused(item, what) {
        verify(window.activeFocusItem === item, (what || "the focus") + ": " + window.activeFocusItem)
    }
    function chips(item) {
        let all = []
        for (const child of item.children) {
            if (child.visible && child.checkable === true && child.choice !== undefined) {
                all.push(child)
            }
            all = all.concat(chips(child))
        }
        return all
    }
    function programme() {
        Programme.discipline = "aikido"
        PracticeGrade.setGrade("aikido", "k5")
        const page = push("ProgrammePage")
        tryVerify(() => page.twoPanes)
        const list = findChild(page, "programmeList")
        tryVerify(() => list.count > 10 && list.itemAtIndex(3))
        return page
    }
    function firstRow(page) {
        const list = findChild(page, "programmeList")
        return list.itemAtIndex(page.rows.findIndex(r => r.kind === "entry"))
    }

    // The grades are one stop: Tab passes them, the arrows go from one to the next.
    function test_chips_one_stop() {
        const page = programme()
        const all = chips(page)
        verify(all.length > 5)
        const chosen = all.find(c => c.checked)
        chosen.forceActiveFocus(Qt.TabFocusReason)
        const at = all.indexOf(chosen)

        keyClick(Qt.Key_Right)
        focused(all[at + 1])
        keyClick(Qt.Key_Left)
        focused(chosen)
        keyClick(Qt.Key_End)
        focused(all[all.length - 1])
        keyClick(Qt.Key_Home)
        focused(all[0])

        keyClick(Qt.Key_Tab)
        verify(all.indexOf(window.activeFocusItem) < 0, "Tab leaves the grades")
        keyClick(Qt.Key_Backtab)
        focused(chosen, "and comes back to the chosen one")
    }

    // One of a set stays chosen when tapped again; the page holds the choice, not the chip.
    function test_chosen_stays_data() {
        return [{ tag: "all notes", page: "AllNotesPage" }, { tag: "technique map", page: "TechniqueMapPage" }]
    }
    function test_chosen_stays(data) {
        const page = push(data.page)
        tryVerify(() => chips(page).some(c => c.checked))
        const chosen = chips(page).filter(c => c.checked)
        compare(chosen.length, 1)
        mouseClick(chosen[0])
        verify(chosen[0].checked, "tapped again: still chosen")
    }

    // The grades of an exam in a course: one stop, and the chosen one stays chosen.
    function test_exam_grades() {
        const uid = Courses.create("Lehrgang", "2027-05-01", "", "", "")
        window.pageStack.push(Qt.resolvedUrl("qrc:/qt/qml/Mitori/qml/CoursePage.qml"), { uid: uid })
        slidIn()
        const page = window.pageStack.currentItem
        findChild(page, "planExam").clicked()
        const grades = () => chips(page).filter(c => c.objectName.startsWith("examGrade_"))
        tryVerify(() => grades().length > 2)
        const chosen = grades().find(c => c.checked)
        chosen.clicked()
        verify(chosen.checked, "tapped again: still chosen")

        compare(grades().filter(c => c.activeFocusOnTab).length, 1, "stops of the Tab key")
        chosen.forceActiveFocus(Qt.TabFocusReason)
        keyClick(Qt.Key_Right)
        focused(grades()[grades().indexOf(chosen) + 1])
        Courses.remove(uid)
    }

    // F6 goes from the list to what stands beside it and back.
    function test_f6_between_panes() {
        const page = programme()
        const row = firstRow(page)
        const pane = findChild(page, "rightPane")
        verify(pane)
        row.forceActiveFocus(Qt.TabFocusReason)
        keyClick(Qt.Key_F6)
        verify(inside(window.activeFocusItem, pane), "F6 from a row: " + window.activeFocusItem)
        keyClick(Qt.Key_F6)
        focused(row, "F6 back")
    }

    // The list went on with the player and its rows were made over: F6 finds the technique again.
    function test_f6_after_scrolling() {
        const page = programme()
        page.grade = "k1"
        const list = findChild(page, "programmeList")
        tryVerify(() => list.count > 60 && firstRow(page))
        const row = firstRow(page)
        const id = row.entry.id
        row.forceActiveFocus(Qt.TabFocusReason)
        keyClick(Qt.Key_F6)
        for (let i = 0; i < list.count; i += 4) {
            list.positionViewAtIndex(i, ListView.Beginning)
            wait(10)
        }
        keyClick(Qt.Key_F6)
        const at = window.activeFocusItem
        compare(at.entry ? at.entry.id : String(at), id)
        verify(at.mapToItem(list, 0, 0).y >= 0, "in view")

        // The same from a grade's chip, which scrolls with the list.
        const chip = chips(page).find(c => c.checked)
        list.positionViewAtBeginning()
        chip.forceActiveFocus(Qt.TabFocusReason)
        keyClick(Qt.Key_F6)
        list.positionViewAtIndex(list.count - 1, ListView.End)
        wait(50)
        keyClick(Qt.Key_F6)
        focused(chip, "F6 back to the chip")
        verify(chip.mapToItem(list, 0, 0).y >= 0, "the chip in view")
    }

    // Back leaves the focus where it was before the page came.
    function test_back_restores_focus() {
        const page = programme()
        const row = firstRow(page)
        row.forceActiveFocus(Qt.TabFocusReason)
        push("SearchPage")
        verify(!row.activeFocus)
        keyClick(Qt.Key_Escape)
        tryCompare(window.pageStack, "depth", 2)
        slidIn()
        tryVerify(() => window.activeFocusItem === row)
    }

    // The same after a dialog.
    function test_dialog_restores_focus() {
        const page = programme()
        const row = firstRow(page)
        row.forceActiveFocus(Qt.TabFocusReason)
        const sheet = findChild(page, "techniqueSheet")
        sheet.entry = row.entry
        sheet.open()
        tryVerify(() => sheet.opened)
        verify(!row.activeFocus)
        keyClick(Qt.Key_Escape)
        tryVerify(() => !sheet.visible)
        tryVerify(() => window.activeFocusItem === row)
    }

    function findCloseButton(item) {
        if (!item) {
            return null
        }
        if (item.icon !== undefined && item.icon.name.startsWith("window-close") && item.visible) {
            return item
        }
        for (const child of item.children) {
            const found = findCloseButton(child)
            if (found) {
                return found
            }
        }
        return null
    }

    // A long notebook on a small phone: the keys scroll the export sheet, from the content and
    // from Close, and Close (in the header, under Shinki in the sheet's own head) shuts it.
    function test_export_sheet_keys() {
        const w = window.width
        const h = window.height
        window.width = 360
        window.height = 640
        const course = Courses.create("Langes Heft", "2026-05-01", "", "", "")
        for (let i = 0; i < 40; i++) {
            verify(Courses.addEntry(course, "Tenkan " + i))
        }
        window.pageStack.push(Qt.resolvedUrl("qrc:/qt/qml/Mitori/qml/CoursePage.qml"), { uid: course })
        slidIn()
        const sheet = findChild(window.pageStack.currentItem, "exportSheet")
        sheet.show()
        tryVerify(() => sheet.opened)
        wait(500)
        const flick = sheet.flickable
        verify(flick && flick.contentHeight > flick.height, "taller than the window")
        compare(flick.contentY, 0)
        keyClick(Qt.Key_Down)
        tryVerify(() => flick.contentY > 0, 1000, "Down scrolls")
        const down = flick.contentY
        keyClick(Qt.Key_PageDown)
        tryVerify(() => flick.contentY > down, 1000, "Page Down scrolls")
        keyClick(Qt.Key_End)
        tryVerify(() => Math.abs(flick.contentY - (flick.contentHeight - flick.height)) < 2, 1000, "End to the text's end")
        keyClick(Qt.Key_Home)
        tryCompare(flick, "contentY", 0)
        const close = findCloseButton(sheet.header) || findCloseButton(sheet.contentItem)
        verify(close, "a close button")
        close.forceActiveFocus()
        verify(close.activeFocus)
        keyClick(Qt.Key_PageDown)
        tryVerify(() => flick.contentY > 0, 1000, "Page Down scrolls from Close")
        keyClick(Qt.Key_Home)
        tryCompare(flick, "contentY", 0)
        mouseClick(close)
        tryVerify(() => !sheet.visible)
        verify(Courses.remove(course))
        window.width = w
        window.height = h
    }
}
