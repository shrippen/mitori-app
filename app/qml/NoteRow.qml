import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import Mitori
import "notes.js" as Notes

// The last note on a technique and a field for a new one (player); "Notes" opens them all.
// It keeps no note: the holder (PlayerView) has the begun text and says when it is saved.
ColumnLayout {
    id: noteRow

    required property var entry
    readonly property var last: Practice.notesRevision >= 0 && entry.id ? Practice.lastNote(entry.id) : ({})
    // Today's notes on it ("Noted today"); without one the last note stands there.
    readonly property var today: Practice.notesRevision >= 0 && Practice.today && entry.id ? Practice.notesToday(entry.id) : []
    // Only the field and Add: the upright player lists the notes and opens them itself.
    property bool fieldOnly: false
    // The begun text, as the holder has it: the field shows it.
    property string draft: ""
    // The least height of the field and Add (a finger's size); 0: as the style has them.
    property real touchHeight: 0

    signal notesRequested()
    // The field got the keyboard focus (the player scrolls it into view above the keyboard).
    signal fieldFocused(Item field)

    // Typed text, for the holder to keep; Add or Enter.
    signal edited(string text)
    signal addRequested()

    onDraftChanged: {
        if (draft !== field.typed) {
            field.put(draft)
        }
    }
    // Another technique starts without the undo history of the one before, also where the draft
    // stays "" (typed and erased again).
    readonly property string entryId: entry.id || ""
    onEntryIdChanged: field.put(draft)
    Component.onCompleted: field.text = draft

    spacing: Look.unit(6)

    LookLabel {
        objectName: "notedToday"
        Layout.fillWidth: true
        visible: !noteRow.fieldOnly && noteRow.today.length > 0
        text: qsTr("Noted today: %1").arg(noteRow.today.map(n => Notes.shownText(n)).join(" · "))
        color: Look.mutedTextColor
        wrapMode: Text.Wrap
        maximumLineCount: 4
        elide: Text.ElideRight
    }
    LookLabel {
        Layout.fillWidth: true
        readonly property string shown: noteRow.today.length > 0 ? "" : Notes.shownText(noteRow.last)
        visible: !noteRow.fieldOnly && shown !== ""
        text: qsTr("Last note: %1").arg(shown)
        color: Look.mutedTextColor
        wrapMode: Text.Wrap
        maximumLineCount: 3
        elide: Text.ElideRight
    }
    RowLayout {
        Layout.fillWidth: true

        LookTextField {
            id: field

            objectName: "noteField"
            // While the holder's draft is put into the field.
            property bool writing: false

            // Puts the holder's text there: not typing, nothing to undo.
            function put(draft: string) {
                writing = true
                // Drops the word the keyboard is still composing, while the old text stands.
                clear()
                // Only another text makes the field forget its undo history, so not "" at once.
                text = " "
                text = draft
                writing = false
            }

            // With the word the keyboard has not committed yet (preedit): it belongs to the
            // technique on screen, so the holder has it before that changes.
            readonly property string typed: text.slice(0, cursorPosition) + preeditText + text.slice(cursorPosition)
            Layout.fillWidth: true
            Layout.minimumHeight: noteRow.touchHeight
            placeholderText: qsTr("Note for today …")
            Accessible.name: qsTr("New note")
            onAccepted: noteRow.addRequested()
            onTypedChanged: {
                if (!writing && typed !== noteRow.draft) {
                    noteRow.edited(typed)
                }
            }
            onActiveFocusChanged: {
                if (activeFocus) {
                    noteRow.fieldFocused(field)
                }
            }
        }
        // The send button (clickdummy `.qnote button`): red, filled, white text; only when the
        // field has something to send.
        LookButton {
            objectName: "addNote"
            Layout.minimumHeight: noteRow.touchHeight
            enabled: field.typed.trim() !== ""
            role: LookButton.Role.Primary
            text: qsTr("Add")
            onClicked: noteRow.addRequested()
        }
        LookToolButton {
            icon.name: "view-pim-notes"
            text: qsTr("Notes")
            display: QQC2.AbstractButton.IconOnly
            objectName: "openNotes"
            visible: !noteRow.fieldOnly
            onClicked: noteRow.notesRequested()
        }
    }
}
