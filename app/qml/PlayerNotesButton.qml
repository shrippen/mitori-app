import QtQuick
import Mitori

// "Notes · 3": opens the technique's notes (the page decides how).
PlayerToggle {
    id: button

    readonly property int noted: Practice.notesRevision >= 0 && button.view.current.id ? Practice.notes(button.view.current.id).length : 0

    onStage: true
    checkable: false
    focusPolicy: Qt.TabFocus
    icon.name: "view-pim-notes"
    text: qsTr("Notes · %1").arg(noted)
    onClicked: button.view.notesRequested(button.view.current)
}
