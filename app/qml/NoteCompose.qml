import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import Mitori

// The line at the foot of the notes of a technique and of a course's notebook: a text, photo and
// voice note (MediaCompose), Add. The page says who saves; a failed save keeps the text.
//
//   [ What was shown?          ] [📷] [🎤] [+ Add]
RowLayout {
    id: compose

    // Saves a note of the text and the media file ("" without one); false keeps both unsaved.
    required property var save
    // The camera page goes on this page's stack; a narrow page shows Add as its icon alone.
    required property Item stackPage
    required property string placeholder
    required property string fieldLabel
    required property string fieldName
    required property string mediaName

    property alias text: field.text
    readonly property bool recording: media.recording

    function clear() {
        field.clear()
    }
    // Stop a running recording: it is kept.
    function finishRecording() {
        media.finish()
    }
    // The typed text as a note.
    function add() {
        return keep("")
    }
    function keep(mediaFile) {
        if (!compose.save(field.text, mediaFile)) {
            return false
        }
        field.clear()
        return true
    }

    LookTextField {
        id: field

        objectName: compose.fieldName
        Layout.fillWidth: true
        placeholderText: compose.placeholder
        Accessible.name: compose.fieldLabel
        onAccepted: compose.add()
    }
    // A photo or voice note becomes a note at once, with the text typed so far.
    MediaCompose {
        id: media

        objectName: compose.mediaName
        stackPage: compose.stackPage
        onAttached: name => {
            if (!compose.keep(name)) {
                Media.discard(name)
            }
        }
    }
    LookButton {
        role: LookButton.Role.Primary
        enabled: field.text.trim() !== ""
        icon.name: "list-add"
        text: qsTr("Add")
        display: compose.stackPage.width < Kirigami.Units.gridUnit * 26 ? QQC2.AbstractButton.IconOnly : QQC2.AbstractButton.TextBesideIcon
        onClicked: compose.add()
    }
}
