import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import Mitori

// The head of a sheet under Shinki (the clickdummy): the grip, the title in the book face, its
// Japanese below it, ✕. Beside a list (`inPane`) there is nothing to pull up or close.
Item {
    id: head

    property string title: ""
    property string japanese: ""
    property bool inPane: false

    signal closeRequested()

    Layout.fillWidth: true
    Layout.preferredHeight: texts.implicitHeight + (head.inPane ? 0 : Look.unit(16))

    // The grip: the sheet is pulled up from the bottom.
    Rectangle {
        visible: !head.inPane
        anchors.top: parent.top
        anchors.horizontalCenter: parent.horizontalCenter
        width: Look.unit(40)
        height: Look.unit(4)
        color: Look.ruleColor
    }

    ColumnLayout {
        id: texts

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.bottomMargin: head.inPane ? 0 : Look.unit(8)
        spacing: 0

        LookLabel {
            objectName: "sheetTitle"
            Layout.fillWidth: true
            text: head.title
            font: Look.sheetTitleFont
            wrapMode: Text.Wrap
        }
        LookLabel {
            Layout.fillWidth: true
            visible: head.japanese !== ""
            text: head.japanese
            font: Look.japaneseFont(Look.defaultFont)
            color: Look.mutedTextColor
        }
    }

    LookToolButton {
        objectName: "sheetClose"
        visible: !head.inPane
        anchors.top: parent.top
        anchors.right: parent.right
        icon.name: "window-close"
        text: qsTr("Close")
        display: QQC2.AbstractButton.IconOnly
        onClicked: head.closeRequested()
    }
}
