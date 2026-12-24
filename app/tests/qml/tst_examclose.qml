import QtQuick
import QtTest
import Mitori

// Closing the window or swiping the page away during an exam round or its rating asks first, under
// the same condition as Back.
TestCase {
    id: test

    name: "ExamClose"
    when: windowShown

    property var window: null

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
        failOnWarning(/ReferenceError|TypeError/)
    }
    // Each case closes the window: it comes back with the start page alone.
    function cleanup() {
        window.show()
        while (window.pageStack.depth > 1) {
            tryVerify(() => !window.pageStack.columnView.moving, 5000, "the slide ends")
            window.pageStack.pop()
        }
    }

    function startRound() {
        const points = Exam.draw("aikido", "k5")
        window.pageStack.push(Qt.resolvedUrl("qrc:/qt/qml/Mitori/qml/ExamRoundPage.qml"),
                              { points: points, discipline: "aikido", grade: "k5" })
        tryVerify(() => window.pageStack.currentItem.points !== undefined)
        return window.pageStack.currentItem
    }
    // Through the round itself, so that the rating replaces it as in the app.
    function startRating() {
        const round = startRound()
        round.index = round.points.length - 1
        round.next()
        tryVerify(() => window.pageStack.currentItem.levels !== undefined)
        return window.pageStack.currentItem
    }

    // Close: the question holds the window, "Keep" leaves all as it was, "Discard" closes.
    function closeTwice(page, name, kept) {
        const dialog = findChild(page, name)
        window.close()
        verify(window.visible, "the window waits")
        tryVerify(() => dialog.opened)
        dialog.reject()
        tryVerify(() => !dialog.visible)
        verify(window.visible, "kept: still open")
        compare(window.pageStack.currentItem, page)
        kept()

        window.close()
        tryVerify(() => dialog.opened, 5000, "asks again")
        dialog.accept()
        tryVerify(() => !window.visible, 5000, "discarded: closed")
    }

    function test_round() {
        const round = startRound()
        verify(window.mayClose(() => {}), "at point 1 there is nothing to lose")
        round.next()
        closeTwice(round, "cancelRoundDialog", () => compare(round.index, 1))
    }

    function test_rating() {
        const end = startRating()
        verify(window.mayClose(() => {}), "nothing rated")
        end.rate(0, 3)
        closeTwice(end, "discardDialog", () => compare(end.levels[0], 3))
    }

    // A swipe steps the stack back without backRequested: it asks too.
    function test_swipe_data() {
        return [
            { tag: "round", dialog: "cancelRoundDialog",
              start: () => { const round = startRound(); round.next(); return round } },
            { tag: "rating", dialog: "discardDialog",
              start: () => { const end = startRating(); end.rate(0, 3); return end } }
        ]
    }
    function test_swipe(data) {
        const page = data.start()
        const dialog = findChild(page, data.dialog)
        const swipe = () => {
            tryVerify(() => !window.pageStack.columnView.moving, 5000, "the slide ends")
            window.pageStack.currentIndex = window.pageStack.currentIndex - 1
            tryVerify(() => window.pageStack.currentItem === page, 3000, "the page stays")
            tryVerify(() => dialog.opened, 3000, "it asks")
        }

        swipe()
        dialog.reject()
        tryVerify(() => !dialog.visible)
        compare(window.pageStack.currentItem, page)

        swipe()
        dialog.accept()
        tryCompare(window.pageStack, "depth", 1)
    }
}
