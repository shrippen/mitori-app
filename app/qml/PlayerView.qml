pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import QtMultimedia
import Mitori
import "technique.js" as Technique

// The player (clickdummy "Player" and "Querformat"): the technique's chapter of the exam video,
// without the black bars, in a loop by default; the style's transport bar with four tempi (sound off
// below 100 %) and single frames; double tap left/right = 2 s back/on. Landscape: the controls in
// a column on the right, or around the picture when there is room. PlayerPage shows it as a page; on a tablet the programme shows it beside
// the list (`compact`: picture above the controls, no Back).
//
// With a picture (and not `compact`) the design "Kino" (owner's choice B): a dark page. Sideways
// (`landscape`, also full screen) the picture fills the page; over it the back button and the name
// at the top left, "Notes" at the top right, the four ratings as a column at the right edge and a
// plate at the foot with the timeline and all controls. Upright: the name, the picture, the
// timeline; in the middle how the technique was rated and its last notes (PlayerHistory) with a
// field for a note; in the thumb zone below the controls, the ratings and the way on. Without a
// picture and beside the list the controls below the picture stay as they were. Swipe up/down on the left half of
// the picture: the screen's brightness, on the right half: the volume (Levels); the picture's
// height is the whole range. Leaving the player gives the screen its brightness back.
//
// This file plays; the arrangements and their controls are files of their own, which get the view:
//   PlayerStage                          the picture, in every arrangement
//   PlayerUprightTitle / PlayerUpright   the phone upright, above and below the picture
//   PlayerSideways                       the phone sideways, over the picture
//   PlayerControls                       else: below the picture
Item {
    id: page

    required property var playlist
    property int index: 0
    // Beside the list on a tablet: always the picture above the controls, no Back button.
    property bool compact: false
    // Full screen (the clickdummy's ⤢ "Player groß"): the page decides what that means.
    property bool big: false
    // Where the first chapter starts, once (the small player's place when it goes full screen).
    property real startAt: -1
    // The old row while list and place change together (setList): no row of the new list at the
    // old place on the way.
    property var heldRow: null
    readonly property var current: heldRow || playlist[index] || ({})
    readonly property VideoPlace shot: VideoPlace {
        entry: page.current
        duration: player.duration
    }
    readonly property string video: shot.video
    // A technique of the training may have no video on the device: a card stands for the picture.
    readonly property bool hasVideo: shot.hasVideo
    // The subtitle tracks of the video's bundle ([{language, source}]), shown on by default: the
    // user's choice (off, or a language) lives in Videos and holds over all videos of the run.
    readonly property var subtitleTracks: Videos.folder !== undefined && hasVideo ? Videos.subtitles(video) : []
    // The language shown, "" for none (off, or the video has no track). The choice's signal and the
    // tracks make the binding read it anew.
    readonly property string subtitleLanguage: Videos.subtitlesOn !== undefined && Videos.subtitleChoice !== undefined
                                               && subtitleTracks.length >= 0 ? Videos.subtitleLanguage(video) : ""
    // The subtitles' text: a share of the picture's height, as on television, so that it grows with
    // the picture (a tablet's is three times a phone's); at Normal never below the smallest that
    // reads on a small upright picture. Settings → Videos scales it (Videos.subtitleScale) after
    // that: Small may go below the minimum on purpose.
    readonly property real subtitleShare: 0.035
    readonly property real subtitleMinPixels: Look.unit(14)
    // Where the technique stands: attack (addition) · grade · position ("Shomen-uchi · 5. Kyu · 3 / 8").
    readonly property string placeText: [Technique.attack(current), current.gradeName,
                                         playlist.length > 1 ? (index + 1) + " / " + playlist.length : ""]
                                        .filter(x => !!x).join(" · ")
    // How many of the playlist are rated today (the training's progress).
    readonly property int practisedCount: Practice.revision >= 0 ? playlist.filter(r => Practice.ratedToday(r.id)).length : 0
    readonly property real from: shot.from
    readonly property real to: shot.to
    readonly property real end: shot.end
    // Beside the list with room (the clickdummy's `.trow`, `.tbelow`): the switches beside the
    // transport, and below them two columns. A narrow pane keeps the one column.
    readonly property bool paneColumns: compact && width >= Look.unit(560)
    // Sideways only with a picture; without a video the card and the controls stand as upright.
    // By the window's height: the page's own changes with the head that this property hides.
    readonly property bool landscape: !compact && hasVideo && (big || width > Window.height)
    // Kino: the dark page with its own controls; upright its middle shows the history.
    readonly property bool kino: !compact && hasVideo
    readonly property bool upright: kino && !landscape
    readonly property string titleWithAddition: Technique.name(current)
    readonly property string titleText: Technique.numbered(current)
    readonly property string timeText2: timeText(player.position - from) + " / " + timeText(to - from)
    readonly property var tempi: [0.25, 0.5, 0.75, 1]
    readonly property int frameMs: 40       // 25 frames per second (PAL DVDs)
    readonly property int jumpMs: 2000      // double tap
    property bool looping: true
    // Each technique starts at 1× (owner, 06.11.2026): its loop and full screen keep the tempo.
    readonly property real normalRate: 1
    // The technique on screen: only another one restarts, a list made anew brings new objects for it.
    property string shownEntry: ""
    // The double tap shows what it did, for a moment (the clickdummy): "2 s ››" on the side that
    // was tapped. The text is a symbol, not a word: it stays the same in every language.
    property string jumpHint: ""
    property bool jumpRight: true
    readonly property string jumpForward: "2 s \u203A\u203A"
    readonly property string jumpBack: "\u2039\u2039 2 s"
    // The tempo (the rail's fields).
    function setSpeed(rate) {
        player.playbackRate = rate
    }
    // "0,25×": the tempo in the locale's numbers.
    readonly property string tempoText: String(player.playbackRate).replace(".", Qt.locale().decimalPoint) + "\u00D7"
    function showJump(right) {
        jumpRight = right
        jumpHint = right ? jumpForward : jumpBack
        jumpTimer.restart()
    }
    Timer {
        id: jumpTimer
        interval: 500
        onTriggered: page.jumpHint = ""
    }
    // Training (today's practice): rating a technique moves on to the next one not yet
    // practised today.
    property bool training: false
    // Start at the chapter once per loaded file: the FFmpeg backend reports LoadedMedia again
    // after every seek, and restarting there would undo each step, jump and timeline move.
    property bool startPending: true
    // Whether a newly loaded chapter plays (off while another page lies above the small player,
    // or before its first tap: it loads at the chapter start and waits).
    property bool autoPlay: true
    // For the UI test: where the video stands (ms) and whether it plays.
    readonly property alias position: player.position
    readonly property alias playing: player.playing
    readonly property alias duration: player.duration
    readonly property alias rate: player.playbackRate
    readonly property alias source: player.source

    // The note begun in the field of Kino: it lives here, so that a turn of the phone (the field is
    // built anew) keeps it. It becomes a note only when added, or when the page is left.
    property var kinoDraft: ({ entry: "", text: "" })
    function keepKinoDraft() {
        if (kinoDraft.text.trim() === "") {
            return
        }
        if (Practice.addNote(kinoDraft.entry, kinoDraft.text)) {
            kinoDraft = { entry: "", text: "" }
        }
    }

    // A note begun: saved now (the page is left, but stays).
    function keepDraft() {
        controlsLoader.item?.keepDraft()
        uprightPart.keepDraft()
        keepKinoDraft()
    }

    // The entry on screen, for the programme list to mark it when the user comes back.
    signal shown(string id)
    // Back (landscape), the training's end and the notes of the technique: the page decides.
    signal backRequested()
    signal trainingEnded()
    signal notesRequested(var entry)
    // The notes of the technique with a note begun in Kino (a short middle has no field for it).
    signal noteDraftRequested(var entry, string text)
    signal commentRequested(var entry)
    signal bigRequested()
    signal bigLeft()
    // The user asked for play; the small player's page needs that for its first tap.
    signal playTapped()

    onCurrentChanged: {
        if (!current.id || current.id === shownEntry) {
            return
        }
        // On creating the page there was no technique before: startAt is the caller's (full screen).
        if (shownEntry !== "") {
            startAt = -1
        }
        // A begun note of Kino whose field is not built (sideways, or this technique has no video):
        // saved on its own technique, as the field does when it is there (NoteRow.onEntryChanged).
        if (!uprightPart?.noteRow && kinoDraft.entry !== "" && kinoDraft.entry !== current.id) {
            keepKinoDraft()
        }
        shownEntry = current.id
        shown(current.id)
        player.playbackRate = normalRate

        // What waited for a tap or was loaded belonged to the technique before.
        holdStart = false
        loadedSource = ""

        // After the bindings of the new entry (from, to): onCurrentChanged runs before them.
        Qt.callLater(page.restartLoaded)
    }
    Component.onCompleted: {
        shownEntry = current.id || ""
        shown(current.id)
    }
    Component.onDestruction: {
        keepKinoDraft()
        player.stop()
        Levels.restore()
    }

    function restart() {
        // Outside the chapter: the small player was still loading.
        player.position = startAt >= from && startAt <= to ? startAt : from
        startAt = -1
        loadedSource = player.source
        if (autoPlay && !holdStart) {
            player.play()
        }
        holdStart = false
    }
    // Another file is still loading: its LoadedMedia restarts.
    function restartLoaded() {
        if (!startPending) {
            restart()
        }
    }

    // The next restart stands. The file changed under the open player (a bundle came or was
    // updated, or went): it waits at the chapter's start for a tap instead of sounding by itself,
    // say under the notes. A first load replaces nothing. Ends with the technique or a tap.
    property url loadedSource
    property bool holdStart: false
    Connections {
        target: Videos
        function onFolderChanged() {
            const loaded = page.loadedSource.toString()
            if (loaded !== "" && Videos.source(page.video).toString() !== loaded) {
                page.holdStart = true
            }
        }
    }
    // Whether it plays, or will when its file is loaded.
    function willPlay() {
        return player.playing || (startPending && autoPlay && !holdStart)
    }
    // Where it stands, or will stand when its file is loaded.
    function placeNow() {
        return startPending ? startAt : player.position
    }
    // What a pane made anew needs of this one (the programme's small player).
    function restState() {
        return { id: current.id, rate: player.playbackRate, looping: looping, playing: willPlay(),
                 source: player.source.toString(), position: placeNow() }
    }
    // Another list, keeping technique `id` if it is in it, else its first. Not the user's choice:
    // a standing video stands at the new technique.
    function setList(list, id) {
        const before = current.id
        const stands = !willPlay()

        heldRow = current
        playlist = list
        index = Math.max(0, list.findIndex(r => r.id === id))
        heldRow = null

        if (current.id !== before) {
            holdStart = stands
        }
    }
    // Play from the chapter start when the video stands at (or after) the chapter end.
    function togglePlay() {
        if (player.playing) {
            player.pause()
            return
        }
        playTapped()    // first: restart() asks autoPlay
        holdStart = false
        if (player.position >= end - frameMs || player.mediaStatus === MediaPlayer.EndOfMedia) {
            restart()
        } else {
            player.play()
        }
    }
    function pause() {
        player.pause()
    }
    function resume() {
        player.play()
    }
    function seek(ms) {
        player.position = Math.max(page.from, Math.min(page.end, ms))
    }
    function step(direction) {
        player.pause()
        player.position = Math.max(from, Math.min(to, player.position + direction * frameMs))
    }
    // One tempo faster (1) or slower (-1), at the ends no further.
    function stepTempo(direction) {
        const at = Math.max(0, Math.min(tempi.length - 1, tempi.indexOf(player.playbackRate) + direction))
        setSpeed(tempi[at])
    }
    // The timeline and "Chapter start": there, the chapter's ends included.
    function moveTo(ms) {
        player.position = ms
    }
    function jump(ms) {
        player.position = Math.max(from, Math.min(to, player.position + ms))
    }
    // Training: the next technique not practised today, after this one and then from the start
    // (one skipped with "next"); when all are, the training ends.
    function nextOpen() {
        for (let k = 1; k < playlist.length; ++k) {
            const i = (index + k) % playlist.length
            if (!Practice.ratedToday(playlist[i].id)) {
                index = i
                return
            }
        }
        trainingEnded()
    }
    function go(direction) {
        const next = index + direction
        if (next >= 0 && next < playlist.length) {
            index = next
        }
    }
    // The button at the rail or the band: out of full screen, else back.
    readonly property string leaveSymbol: big ? "view-restore" : "go-previous-view"
    readonly property string leaveText: big ? qsTr("Exit full screen") : qsTr("Back")
    function leave() {
        if (big) {
            bigLeft()
            return
        }
        backRequested()
    }
    function timeText(ms) {
        const s = Math.max(0, Math.round(ms / 100) / 10)
        return s.toLocaleString(Qt.locale(), "f", 1) + " s"
    }

    MediaPlayer {
        id: player

        source: page.shot.file
        videoOutput: stage.output
        audioOutput: AudioOutput {
            muted: player.playbackRate < 1 || !Levels.sound
            volume: Levels.playerVolume
        }
        // The screen stays on while it plays (the switch "Screen on"), not while it stands.
        onPlayingChanged: Levels.setPlayback(player.playing ? Levels.Playback.Playing : Levels.Playback.Stopped)
        onSourceChanged: page.startPending = true
        onMediaStatusChanged: {
            if (player.mediaStatus === MediaPlayer.LoadedMedia && page.startPending) {
                page.startPending = false
                page.restart()
            }
        }
        onPositionChanged: {
            if (page.to <= 0 || player.position < page.end) {
                return
            }
            if (page.looping) {
                player.position = page.from
            } else {
                player.pause()
            }
        }
    }

    // The bar's keys (K, L, Home, + −, , .) work as soon as the player opens, not only after a
    // click into the bar; it lets Space and the arrows through to the handlers below.
    Keys.forwardTo: [controlsLoader.item ? controlsLoader.item.bar : null]
    Keys.onSpacePressed: page.togglePlay()
    Keys.onLeftPressed: page.step(-1)
    Keys.onRightPressed: page.step(1)
    // The bar's keys also in Kino, where the bar is not in view and forwards nothing.
    Keys.onPressed: event => {
        // A handler accepts every key unless told otherwise: the others (Back, Escape) go on.
        event.accepted = false
        if (!page.kino) {
            return
        }
        event.accepted = true
        switch (event.key) {
        case Qt.Key_K: page.togglePlay(); break
        case Qt.Key_L: page.looping = !page.looping; break
        case Qt.Key_Home: player.position = page.from; break
        case Qt.Key_Comma: page.step(-1); break
        case Qt.Key_Period: page.step(1); break
        case Qt.Key_Plus:
        case Qt.Key_Equal: page.stepTempo(1); break
        case Qt.Key_Minus: page.stepTempo(-1); break
        default: event.accepted = false
        }
    }
    Keys.onEscapePressed: event => {
        // Beside the programme's list there is nothing to leave.
        event.accepted = page.big || !page.compact || page.training
        if (page.big) {
            page.bigLeft()
        } else if (event.accepted) {
            page.backRequested()
        }
    }

    // The size of a finger (44 units) for every control of Kino.
    readonly property real touch: Look.unit(44)

    // The dark ground of Kino, upright and sideways (the clickdummy's `.qrail`).
    Rectangle {
        anchors.fill: parent
        visible: page.kino
        color: Look.stageColor
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        PlayerUprightTitle {
            view: page
            visible: page.upright
            Layout.fillWidth: true
            Layout.leftMargin: Look.unit(8)
            Layout.rightMargin: Look.unit(16)
            Layout.topMargin: Look.unit(8)
            Layout.bottomMargin: Look.unit(8)
        }
        // The picture, taller than what shows of it.
        PlayerStage {
            id: stage

            view: page
            footTop: sidewaysPart.plateTop
            visible: page.hasVideo
            Layout.fillWidth: true
            Layout.fillHeight: page.landscape
            Layout.preferredHeight: page.landscape ? -1 : width / ratio
            // Beside the list the controls keep the room they need, on a small tablet half the height,
            // less if the transport bar would leave the view (a taller head, Shinki).
            Layout.maximumHeight: page.compact ? Math.max(page.height - (controlsLoader.item?.neededHeight ?? 0),
                                                          Math.min(page.height / 2, page.height - (controlsLoader.item?.barHeight ?? 0)))
                                               : Number.POSITIVE_INFINITY
        }
        PlayerUpright {
            id: uprightPart

            view: page
            visible: page.upright
            Layout.fillWidth: true
            Layout.fillHeight: true
        }
        // The controls scroll when they do not fit. Not built with Kino, which has its own.
        Loader {
            id: controlsLoader

            Layout.fillWidth: true
            Layout.fillHeight: true             // portrait: the picture stays at the top
            active: !page.kino
            visible: active

            sourceComponent: Component {
                PlayerControls {
                    view: page
                    anchors.fill: parent
                }
            }
        }
    }

    // Over the picture; above the stage so that a tap lands here and not on the picture's gestures.
    PlayerSideways {
        id: sidewaysPart

        view: page
        visible: page.landscape
        anchors.fill: parent
        z: 19
    }
}
