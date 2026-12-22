pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import Mitori

// A grade without forms: what the catalog knows of it.
QQC2.Control {
    id: card

    // As Programme.gradeChips() gives it.
    property var grade: ({})

    padding: Look.cardPadding
    background: LookCard {}

    contentItem: ColumnLayout {
        spacing: Kirigami.Units.largeSpacing

        LookGroupHead {
            Layout.fillWidth: true
            title: card.grade.name || ""
            japanese: card.grade.jp || ""
        }
        Repeater {
            model: [{ label: qsTr("Meaning"), value: card.grade.bedeutung },
                    { label: qsTr("Content"), value: card.grade.inhalt },
                    { label: qsTr("Waiting time"), value: card.grade.abstand }].filter(f => f.value)

            LookFormRow {
                id: fact

                required property var modelData

                label: modelData.label

                LookLabel {
                    Layout.fillWidth: true
                    text: fact.modelData.value
                    wrapMode: Text.Wrap
                }
            }
        }
        LookLabel {
            objectName: "gradeCardNote"
            Layout.fillWidth: true
            text: qsTr("The forms of this grade are not in the app yet.")
            color: Look.mutedTextColor
            wrapMode: Text.Wrap
        }
    }
}
