import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import Mitori

// What goes out when a notebook is exported (clickdummy "Exportieren"): the archive's name, how
// many photos and voice notes, its size and the text of notizbuch.md; then Share (only where the
// system has a share dialog, Courses.canShare) and Save. A BottomSheet, as TechniqueSheet.
BottomSheet {
    id: sheet

    property string uid: ""
    // Courses.exportPreview, read on opening.
    property var preview: ({})
    property bool shareable: Courses.canShare

    signal saveRequested()

    function show() {
        sheet.preview = Courses.exportPreview(sheet.uid)
        sheet.open()
    }

    title: sheet.preview.title || ""
    keysItem: column

    ColumnLayout {
        id: column

        spacing: Kirigami.Units.smallSpacing
        Keys.onPressed: event => sheet.scrollKey(event)

        SheetHead {
            visible: sheet.shinkiSheet
            title: sheet.title
            onCloseRequested: sheet.close()
        }

        LookLabel {
            objectName: "exportFile"
            Layout.fillWidth: true
            text: sheet.preview.name || ""
            color: Look.mutedTextColor
            wrapMode: Text.WrapAtWordBoundaryOrAnywhere
        }
        LookLabel {
            objectName: "exportCounts"
            Layout.fillWidth: true
            text: [qsTr("%n photo(s)", "", sheet.preview.photos || 0),
                   qsTr("%n voice note(s)", "", sheet.preview.voices || 0),
                   sheet.preview.size || ""].join(" · ")
            wrapMode: Text.Wrap
        }
        LookLabel {
            objectName: "exportMissing"
            Layout.fillWidth: true
            visible: (sheet.preview.missing || 0) > 0
            text: qsTr("%n file(s) are not on this device and stay out.", "", sheet.preview.missing || 0)
            color: Look.neutralTextColor
            wrapMode: Text.Wrap
        }

        // Before the text, so they stay in view with a long notebook. Wraps on a small phone.
        Flow {
            Layout.fillWidth: true
            Layout.topMargin: Kirigami.Units.largeSpacing
            spacing: Kirigami.Units.smallSpacing

            LookButton {
                objectName: "exportShare"
                visible: sheet.shareable
                role: LookButton.Role.Primary
                icon.name: "document-share"
                text: qsTr("Share …")
                onClicked: {
                    Courses.shareNotebook(sheet.uid)    // a failure shows on the page
                    sheet.close()
                }
            }
            LookButton {
                objectName: "exportSave"
                role: sheet.shareable ? LookButton.Role.Normal : LookButton.Role.Primary
                icon.name: "document-save"
                text: qsTr("Save")
                onClicked: {
                    sheet.close()
                    sheet.saveRequested()
                }
            }
        }
        LookLabel {
            objectName: "exportAbout"
            Layout.fillWidth: true
            text: qsTr("A small archive: Markdown, photos and voice notes.")
            color: Look.mutedTextColor
            font: Look.smallFont
            wrapMode: Text.Wrap
        }

        // The file as it goes out; what the user wrote is text, never markup.
        Rectangle {
            Layout.fillWidth: true
            Layout.topMargin: Kirigami.Units.largeSpacing
            implicitHeight: exportText.implicitHeight + 2 * Kirigami.Units.smallSpacing
            color: Look.chipColor

            LookLabel {
                id: exportText

                objectName: "exportText"
                anchors.fill: parent
                anchors.margins: Kirigami.Units.smallSpacing
                text: sheet.preview.text || ""
                textFormat: Text.PlainText
                font: Look.smallFont
                wrapMode: Text.WrapAtWordBoundaryOrAnywhere
            }
        }
    }
}
