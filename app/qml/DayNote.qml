import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import Mitori
import "notes.js" as Notes

// One note or course entry of a DayList: its line on a card, its photo or voice note; press and
// hold, right-click or Enter asks to change it. What a page adds as children stands below.
ColumnLayout {
    id: note

    required property var modelData
    // The line's objectName.
    property string lineName: "note"
    // Before the line, e.g. the entry's time.
    property string prefix: ""
    // Spoken after the line: what pressing does.
    required property string hint
    readonly property Item line: label

    signal editRequested()

    Layout.fillWidth: true
    spacing: Kirigami.Units.smallSpacing

    LookLabel {
        id: label

        // The note, also for tests that find the label.
        readonly property var modelData: note.modelData

        objectName: note.lineName
        Layout.fillWidth: true
        text: note.prefix + Notes.shownText(note.modelData)
        wrapMode: Text.Wrap
        padding: Kirigami.Units.smallSpacing
        // Keyboard and screen readers: Tab to the note, Enter (or the press action) opens the
        // editor.
        activeFocusOnTab: true
        background: Rectangle {
            color: Look.cardColor
            border.width: label.activeFocus ? Look.focusWidth : 0
            border.color: Look.focusColor
        }
        Accessible.role: Accessible.Button
        Accessible.name: Notes.shownText(note.modelData)
        Accessible.description: note.hint
        Accessible.onPressAction: note.editRequested()
        Keys.onReturnPressed: note.editRequested()
        Keys.onEnterPressed: note.editRequested()

        TapHandler {
            acceptedButtons: Qt.LeftButton
            onLongPressed: note.editRequested()
        }
        TapHandler {
            acceptedButtons: Qt.RightButton
            onTapped: note.editRequested()
        }
    }
    MediaView {
        Layout.fillWidth: true
        media: note.modelData.media || ""
    }
}
