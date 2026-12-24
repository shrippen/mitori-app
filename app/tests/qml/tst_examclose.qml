import QtQuick
import QtTest
import Mitori

// Closing the window during an exam round or its rating asks first, under the same condition as Back.
PageCase {
    id: test

    name: "ExamClose"

    function init() {
        failOnWarning(/ReferenceError|TypeError/)
    }
    // Each case closes the window: it comes back with the start page alone.
    function cleanup() {
        window.show()
        popAll()
    }

    function startRound() {
        const points = Exam.draw("aikido", "k5")
        push("ExamRoundPage", { points: points, discipline: "aikido", grade: "k5" })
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
}
