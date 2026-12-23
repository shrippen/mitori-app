pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import Mitori

// Beside the programme's list (tablet): the small player, or the sheet of a technique without a
// video. The player stays under the sheet, paused: its place and tempo wait for its row. It goes
// full screen from here, and a pane made anew takes over where the one before stood.
Item {
    id: beside

    // The programme page: the sheet's host, its stack for the pages opened from here.
    required property Kirigami.Page host
    required property var playlist
    required property string lastId
    required property var paneEntry
    // List and player side by side.
    required property bool split
    // The page is the one shown: the player rests under another.
    required property bool inView

    // The small player stands at another technique.
    signal shown(string id)
    signal bigOpening()
    signal playRequested(var entry)
    signal lessonRequested(var entry)

    objectName: "rightPane"

    // The small player, typed for the calls below.
    readonly property PlayerView player: pane.item as PlayerView
    readonly property bool ready: pane.status === Loader.Ready
    // The first tap came (play control, a row, full screen): chosen techniques now play at once.
    // Here, not in the player: turning the tablet makes the pane anew.
    property bool started: false
    // What the small player left when it went, for the pane made anew (same reason):
    // { id, rate, looping, position, playing, source }; taken once.
    property var paneRest: null
    // Follows split, one step behind: the pane still says where it stood before it goes (a Loader
    // has ended its item's functions by the time anyone hears of it).
    property bool paneOn: false
    onSplitChanged: {
        if (!split && player) {
            paneRest = player.restState()
        }
        paneOn = split
    }
    Component.onCompleted: paneOn = split

    Loader {
        id: pane

        objectName: "playerPane"
        anchors.fill: parent
        active: beside.paneOn
        visible: active && !beside.paneEntry
        onLoaded: {
            beside.restorePane()
            beside.resumeFromBig()    // second: what full screen left is newer
        }

        sourceComponent: PlayerView {
            id: paneView

            compact: true
            autoPlay: beside.inView && beside.started && !beside.paneEntry
            onPlayTapped: beside.started = true
            playlist: beside.playlist
            // The chosen technique (also after the pane is made anew, turning the tablet).
            index: Math.max(0, beside.playlist.findIndex(r => r.id === beside.lastId))
            // First values only: setList changes both in one step, bindings one after the other.
            Component.onCompleted: {
                paneView.playlist = beside.playlist
                paneView.index = paneView.index
            }
            onShown: id => {
                if (id) {
                    beside.shown(id)
                }
            }
            onBigRequested: beside.openBig()
            onCommentRequested: entry => beside.host.Kirigami.PageStack.push(Qt.resolvedUrl("CommentPage.qml"), { entry: entry })
            onNotesRequested: entry => beside.host.Kirigami.PageStack.push(Qt.resolvedUrl("NotesPage.qml"), { entry: entry })
        }
    }

    Loader {
        objectName: "sheetPane"
        anchors.fill: parent
        active: !!beside.paneEntry

        sourceComponent: LookScrollView {
            contentWidth: availableWidth
            clip: true

            Flickable {
                id: paneFlick

                contentHeight: paneBody.implicitHeight + 2 * paneBody.y
                boundsBehavior: Flickable.StopAtBounds
                readonly property LookFocusFollow focusFollow: LookFocusFollow { flickable: paneFlick }

                // A column that reads (the clickdummy's `.sheet.inline`).
                TechniqueBody {
                    id: paneBody

                    objectName: "paneSheet"
                    x: Look.unit(28)
                    y: Look.unit(28)
                    width: Math.min(paneFlick.width - 2 * x, Kirigami.Units.gridUnit * 36)
                    inPane: true
                    entry: beside.paneEntry || ({})
                    host: beside.host
                    plays: TechniqueBody.Plays.InHost
                    onScrollKey: event => paneBody.scrollIn(paneFlick, event)
                    onPlayRequested: entry => beside.playRequested(entry)
                    // Not in the grade's list: the dialog shows it, the pane keeps its own.
                    onLessonRequested: entry => beside.lessonRequested(entry)
                }
            }
        }
    }

    // A pane made anew (the tablet turned, the window narrowed, back from the grade card): playing
    // plays on, standing stands, the loop stays. The same technique keeps its tempo and place; another
    // one chosen meanwhile starts at 1×. A new file of it waits at the chapter's start, as in an open
    // player, also when full screen left a place in the old one.
    function restorePane() {
        const now = beside.player
        const rest = beside.paneRest
        beside.paneRest = null
        if (!now || !rest) {
            return
        }

        now.holdStart = !rest.playing
        now.looping = rest.looping
        if (rest.id !== now.current.id) {
            return
        }

        now.setSpeed(rest.rate)
        if (rest.source === now.source.toString()) {
            now.startAt = rest.position
        } else {
            now.holdStart = true
            beside.bigResume = null
        }
    }

    // The small player goes full screen where it stands; back here it stays where it was, playing
    // or paused as full screen left it. The pane may be gone by then (a window turned for full screen is no longer wide): the values
    // wait until it is made anew.
    property var bigResume: null
    function resumeFromBig() {
        const now = beside.player
        if (!now || !bigResume) {
            return
        }
        now.holdStart = !bigResume.playing
        now.looping = bigResume.looping
        now.setSpeed(bigResume.rate)
        if (now.duration > 0) {
            now.seek(bigResume.position)
            if (bigResume.playing) {
                now.resume()
            }
        } else {
            now.startAt = bigResume.position    // still loading: restart() would go to the start
        }
        bigResume = null
    }
    function openBig() {
        const wasPlaying = beside.player.willPlay()   // before started: it asks autoPlay
        beside.started = true     // full screen plays
        beside.bigOpening()
        const small = beside.player
        const window = beside.host.QQC2.ApplicationWindow.window as Kirigami.ApplicationWindow
        const player = window.pageStack.push(Qt.resolvedUrl("PlayerPage.qml"), {
            playlist: small.playlist, index: small.index, bigOnly: true, startAt: small.placeNow(), looping: small.looping
        }) as PlayerPage
        player.setSpeed(small.rate)
        player.big = true
        // Back in the small player: the same place, tempo and loop.
        // Left before its file loaded, full screen played nothing: as the small player was.
        player.bigEnded.connect((position, rate, looping, playing) => {
            bigResume = { position: position, rate: rate, looping: looping,
                          playing: player.startPending ? wasPlaying : playing }
            resumeFromBig()
        })
        player.shown.connect(id => beside.shown(id))
    }
}
