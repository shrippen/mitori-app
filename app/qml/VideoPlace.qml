import QtQuick
import Mitori

// Where a technique lies in its video: the file, the chapter in it and the picture without its
// black bars. Both players (PlayerView, PlayerMini) play from here.
//   entry ──► video ──► file ──► place (from, to, end) and crop
QtObject {
    id: shot

    property var entry: ({})
    // The loaded file's length (ms), 0 before.
    property real duration: 0
    // Before the end of the file: a player there no longer seeks back.
    readonly property int endGapMs: 250

    readonly property string video: entry && entry.video ? entry.video.video : ""
    // The video's file now; it reports only a real change. All that belongs to a file hangs on it:
    // when a bundle comes or goes, picture, times and cut change together.
    readonly property url file: Videos.folder !== undefined && video !== "" ? Videos.source(video) : ""
    readonly property bool hasVideo: file.toString() !== ""
    // A loaded bundle brings its own cut points; they fit its file.
    readonly property var place: video !== "" && file !== undefined ? Videos.place(entry.id, entry.video) : null
    readonly property real from: place ? place.von * 1000 : 0
    readonly property real to: place ? place.bis * 1000 : 0
    // Where the loop turns: the chapter end, but never the end of the file (the last chapter of a
    // video ends with it).
    readonly property real end: duration > 0 ? Math.min(to, duration - endGapMs) : to
    readonly property var crop: file !== undefined ? Videos.crop(video) : ({})
    readonly property real ratio: crop.verhaeltnis || 16 / 9
}
