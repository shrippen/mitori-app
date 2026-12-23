import QtQuick
import QtQuick.Layouts
import Mitori

// Upright (the phone, design Kino), above the picture: back, the name, the kanji and the notes button.
RowLayout {
    id: title

    required property PlayerView view

    objectName: "kinoTitleRow"
    Layout.fillWidth: true
    Layout.leftMargin: Look.unit(8)
    Layout.rightMargin: Look.unit(16)
    Layout.topMargin: Look.unit(8)
    Layout.bottomMargin: Look.unit(8)
    spacing: Look.unit(6)

    PlayerRailButton {
        objectName: "kinoBack"
        symbol: title.view.leaveSymbol
        text: title.view.leaveText
        onClicked: title.view.leave()
    }
    // The name may take two lines, the kanji stands below it: nothing is cut on 360 px.
    ColumnLayout {
        Layout.fillWidth: true
        spacing: 0

        LookLabel {
            objectName: "kinoTitle"
            Layout.fillWidth: true
            wrapMode: Text.Wrap
            maximumLineCount: 2
            elide: Text.ElideRight
            text: title.view.titleText
            color: Look.stageTextColor
            font: Look.sheetTitleFont
        }
        LookLabel {
            Layout.fillWidth: true
            visible: text !== ""
            elide: Text.ElideRight
            text: title.view.current.jp || ""
            font: Look.japaneseFont(Look.defaultFont)
            color: Look.stageTextColor
            opacity: 0.7
        }
    }
    PlayerNotesButton {
        view: title.view
        objectName: "kinoNotes"
    }
}
