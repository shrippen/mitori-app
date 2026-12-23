import QtQuick
import Mitori

// A text begun in the field of a page and not added asks before it goes. The page (stackPage)
// gives add(), busy and finishBusy().
LeaveDialog {
    id: dialog

    required property var field
    readonly property string begun: field.text.trim()

    asking: begun !== ""
    busy: stackPage.busy
    finish: () => dialog.stackPage.finishBusy()
    text: qsTr("“%1” is not saved yet.").arg(begun)
    save: () => dialog.stackPage.add()
    discard: () => dialog.field.clear()
}
