import QtQuick
import Mitori

// Technique sheet (clickdummy "Programm", row tapped): TechniqueBody as a dialog.
BottomSheet {
    id: sheet

    property alias entry: column.entry
    // The page it opens over, and who plays (TechniqueBody).
    property alias host: column.host
    property alias plays: column.plays
    property alias playable: column.playable
    readonly property bool hasVideo: column.hasVideo
    readonly property var steps: column.steps
    readonly property int noteCount: column.noteCount

    signal playRequested(var entry)

    title: column.title
    keysItem: column

    function show(entry) {
        sheet.entry = entry
        sheet.open()
    }

    TechniqueBody {
        id: column

        onScrollKey: event => sheet.scrollKey(event)
        onCloseRequested: sheet.close()
        onPlayRequested: entry => sheet.playRequested(entry)
        // The same technique in the programme, or in a learning video: this sheet shows it.
        onProgrammeRequested: entry => sheet.entry = entry
        onLessonRequested: entry => sheet.entry = entry
    }
}
