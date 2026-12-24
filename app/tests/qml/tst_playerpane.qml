import QtQuick
import QtTest
import Mitori

// The small player beside the programme's list, with a clip that really plays (tst_ui.cpp).
PageCase {
    name: "PlayerPane"
    startWidth: 1280
    activation: PageCase.Activation.Requested

    // The limit only tells a hang from a slow machine.
    readonly property int mediaLoads: 30000

    function afterClose() {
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
        const page = push("ProgrammePage")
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
