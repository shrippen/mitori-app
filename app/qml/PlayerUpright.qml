pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import Mitori

// Upright (the phone, design Kino), below the picture: the timeline; in the middle how the
// technique was rated, its last notes and a field for one; in the thumb zone the controls, the
// ratings and the way on.
ColumnLayout {
    id: upright

    required property PlayerView view
    // The note field, null while it is not built.
    readonly property alias noteRow: kinoNote.item

    spacing: 0

    // Upright, below the picture: the timeline with its marks, where the technique stands, the time.
    ColumnLayout {
        objectName: "kinoScrub"
        Layout.fillWidth: true
        Layout.leftMargin: Look.unit(16)
        Layout.rightMargin: Look.unit(16)
        spacing: 0

        PlayerScrub {
            view: upright.view
            objectName: "kinoTimeline"
            Layout.fillWidth: true
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: Look.unit(10)

            LookLabel {
                objectName: "kinoPlace"
                Layout.fillWidth: true
                elide: Text.ElideRight
                text: upright.view.placeText
                color: Look.stageTextColor
                opacity: 0.7
                font: Look.smallFont
            }
            LookLabel {
                objectName: "kinoTime"
                text: upright.view.timeText2
                color: Look.stageTextColor
                font: Look.smallFont
            }
        }
    }

    // Upright, the middle: how it was rated, the last notes and a field for today's. It scrolls
    // when the phone is short; it never ends up empty (PlayerHistory says so).
    Flickable {
        id: middle

        objectName: "kinoMiddle"
        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.minimumHeight: Look.unit(64)
        contentHeight: middleColumn.implicitHeight + Look.unit(16)
        // Too short for the bars, the notes and the field (a small phone): the bars, a "Notes · n"
        // line and a button to the note input instead. A field being typed in stays, whatever the
        // height. `needed` is what the full middle took the last time it was shown (the fonts of
        // the style decide), so the switch follows the style and not a fixed number.
        property real needed: 0
        readonly property bool tight: needed > 0 && height < needed && !(focusedField && focusedField.activeFocus)
        function measure() {
            if (tight || !kinoNote.item) {
                return
            }
            needed = kinoHistoryRow.implicitHeight + middleColumn.spacing + kinoNote.item.implicitHeight + Look.unit(16)
        }
        onContentHeightChanged: Qt.callLater(measure)
        boundsBehavior: Flickable.StopAtBounds
        clip: true

        // The note field while it has the focus, kept in view as the height changes (keyboard).
        property Item focusedField: null
        function showFocusedField() {
            if (!focusedField || !focusedField.activeFocus) {
                return
            }
            const y = focusedField.mapToItem(middleColumn, 0, 0).y
            contentY = Math.max(0, Math.min(contentHeight - height,
                                            y - height + focusedField.height + Look.unit(16)))
        }
        onHeightChanged: Qt.callLater(showFocusedField)
        readonly property LookFocusFollow focusFollow: LookFocusFollow { flickable: middle }

        ColumnLayout {
            id: middleColumn

            x: Look.unit(16)
            y: middle.tight ? Look.unit(4) : Look.unit(8)
            width: middle.width - Look.unit(32)
            spacing: Look.unit(10)

            RowLayout {
                id: kinoHistoryRow

                Layout.fillWidth: true
                spacing: Look.unit(12)

                PlayerHistory {
                    id: kinoHistory

                    objectName: "kinoHistory"
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignTop
                    compact: middle.tight
                    entry: upright.view.current.id || ""
                }
                ColumnLayout {
                    visible: middle.tight
                    Layout.alignment: Qt.AlignTop
                    spacing: Look.unit(2)

                    PlayerToggle {
                        view: upright.view
                        objectName: "kinoAddNote"
                        onStage: true
                        checkable: false
                        focusPolicy: Qt.TabFocus
                        icon.name: "view-pim-notes"
                        // A note begun in the field (the middle got short): it goes on in the notes.
                        text: upright.view.noteDraft.text !== "" ? qsTr("Continue note …") : qsTr("Add note")
                        onClicked: {
                            const draft = upright.view.noteDraft
                            if (draft.text.trim() === "") {
                                upright.view.notesRequested(upright.view.current)
                                return
                            }
                            upright.view.noteDraft = upright.view.noDraft
                            upright.view.noteDraftRequested(upright.view.current, draft.text)
                        }
                    }
                }
            }
            // Only upright: beside the list the one in the controls is the note field.
            Loader {
                id: kinoNote

                objectName: "kinoNote"
                Layout.fillWidth: true
                active: upright.view.upright && !middle.tight
                visible: active

                sourceComponent: NoteRow {
                    fieldOnly: true
                    touchHeight: upright.view.touch
                    entry: upright.view.current
                    draft: upright.view.noteDraft.text
                    onEdited: text => upright.view.editDraft(text)
                    onAddRequested: upright.view.saveDraft()
                    onFieldFocused: field => {
                        middle.focusedField = field
                        Qt.callLater(middle.showFocusedField)
                    }
                }
            }

            // The training's playlist and the positions of a sequence below the note field, as
            // in the controls (the picture does not give way to them).
            PlayerTrainingList {
                Layout.fillWidth: true
                visible: upright.view.training && upright.view.upright
                playlist: upright.view.playlist
                current: upright.view.index
                practised: upright.view.practisedCount
                onChosen: index => upright.view.index = index
            }
            Loader {
                Layout.fillWidth: true
                active: upright.view.upright

                sourceComponent: StepList {
                    steps: upright.view.current.steps || []
                }
            }
        }
    }

    // Upright, the thumb zone: tempo, loop and subtitles; the transport; the ratings; the way on.
    ColumnLayout {
        objectName: "thumbZone"
        Layout.fillWidth: true
        Layout.leftMargin: Look.unit(16)
        Layout.rightMargin: Look.unit(16)
        // A short phone (360 × 640) gives up some air so that the zone stays in view.
        readonly property bool short: upright.view.height < Look.unit(600)
        Layout.topMargin: short ? Look.unit(2) : Look.unit(6)
        Layout.bottomMargin: short ? Look.unit(4) : Look.unit(12)
        spacing: short ? Look.unit(4) : Look.unit(8)

        RowLayout {
            Layout.fillWidth: true

            PlayerTempoRow {
                view: upright.view
            }
            Item {
                Layout.fillWidth: true
            }
            PlayerToggle {
                view: upright.view
                objectName: "thumbLoop"
                onStage: true
                focusPolicy: Qt.TabFocus
                icon.name: "media-playlist-repeat"
                Accessible.name: qsTr("Loop")
                checkable: false
                checked: upright.view.looping
                onClicked: upright.view.looping = !upright.view.looping
            }
            PlayerSubtitleSwitch {
                view: upright.view
                onStage: true
                focusPolicy: Qt.TabFocus
            }
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: Look.unit(8)

            PlayerSoundToggle {
                view: upright.view
                objectName: "thumbSound"
                onStage: true
                focusPolicy: Qt.TabFocus
                text: ""
                Accessible.name: upright.view.rate < 1 ? qsTr("Silent in slow motion") : qsTr("Sound")
            }
            Item {
                Layout.fillWidth: true
            }
            PlayerRailButton {
                objectName: "thumbFrameBack"
                symbol: "go-previous"
                text: qsTr("Frame back")
                onClicked: upright.view.step(-1)
            }
            PlayerPlayButton {
                view: upright.view
                objectName: "thumbPlay"
                Layout.preferredWidth: upright.view.touch + (parent.parent.short ? 0 : Look.unit(12))
                Layout.preferredHeight: Layout.preferredWidth
            }
            PlayerRailButton {
                objectName: "thumbFrameOn"
                symbol: "go-next"
                text: qsTr("Frame on")
                onClicked: upright.view.step(1)
            }
            Item {
                Layout.fillWidth: true
            }
            PlayerAwakeToggle {
                view: upright.view
                objectName: "thumbAwake"
                onStage: true
                focusPolicy: Qt.TabFocus
                text: ""
                Accessible.name: qsTr("Screen on")
            }
        }
        PlayerRatingBar {
            view: upright.view
            objectName: "kinoRating"
            Layout.fillWidth: true
            buttonHeight: parent.short ? upright.view.touch : Look.unit(52)
        }
        // Short words: as wide as they need.
        RowLayout {
            objectName: "kinoNeighbours"
            Layout.fillWidth: true

            PlayerToggle {
                view: upright.view
                onStage: true
                checkable: false
                focusPolicy: Qt.TabFocus
                enabled: upright.view.index > 0
                icon.name: "media-skip-backward"
                display: Tablet.tight(upright.view.width) ? QQC2.AbstractButton.IconOnly : QQC2.AbstractButton.TextBesideIcon
                text: qsTr("Previous")
                Accessible.name: qsTr("Previous technique")
                onClicked: upright.view.go(-1)
            }
            Item {
                Layout.fillWidth: true
            }
            PlayerToggle {
                view: upright.view
                onStage: true
                checkable: false
                focusPolicy: Qt.TabFocus
                enabled: upright.view.index < upright.view.playlist.length - 1
                icon.name: "media-skip-forward"
                display: Tablet.tight(upright.view.width) ? QQC2.AbstractButton.IconOnly : QQC2.AbstractButton.TextBesideIcon
                text: qsTr("Next")
                Accessible.name: qsTr("Next technique")
                onClicked: upright.view.go(1)
            }
        }
    }
}
