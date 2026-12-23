.pragma library

.import Mitori as App

// A note or course entry in one line: its text; without one what it holds.
function shownText(note) {
    if (note.text) {
        return note.text
    }
    const kind = App.Media.kind(note.media || "")
    if (kind === App.Media.Kind.Photo) {
        return qsTr("Photo")
    }
    return kind === App.Media.Kind.Voice ? qsTr("Voice note") : ""
}
