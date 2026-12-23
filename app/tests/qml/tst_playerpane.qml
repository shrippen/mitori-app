import QtQuick
import QtTest
import Mitori

// The small player beside the programme's list, with a clip that really plays (tst_ui.cpp).
TestCase {
    name: "PlayerPane"
    when: windowShown

    property var window: null
    // The limit only tells a hang from a slow machine.
    readonly property int mediaLoads: 30000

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
        Videos.folder = ""
    }

    // Well inside the chapter: its start would not pass for the same place.
    function movedOn(player) {
        const place = player.from + 5000
        player.pause()
        player.seek(place)
        tryVerify(() => Math.abs(player.position - place) < 300, 5000)
    }

    // "Chapter start" on the bar and Home go back to where the chapter begins.
    function test_chapter_start() {
        Videos.folder = uiDataDir + "/played-long"
        Programme.discipline = "aikido"
        PracticeGrade.setGrade("aikido", "k5")
        window.pageStack.push(Qt.resolvedUrl("qrc:/qt/qml/Mitori/qml/ProgrammePage.qml"))
        const page = window.pageStack.currentItem
        tryVerify(() => page.split && page.player && page.player.duration > 0, mediaLoads)
        const player = page.player
        const bar = findChild(player, "transportBar")

        movedOn(player)
        bar.rewind()
        tryVerify(() => Math.abs(player.position - player.from) < 300, 5000, "by the bar")

        movedOn(player)
        bar.forceActiveFocus()
        tryVerify(() => bar.activeFocus)
        keyClick(Qt.Key_Home)
        tryVerify(() => Math.abs(player.position - player.from) < 300, 5000, "by Home")
    }
}
