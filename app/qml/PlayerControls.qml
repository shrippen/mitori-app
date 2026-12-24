pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import Mitori

// The player's other view (beside the list on a tablet, or without a picture): the controls
// below the picture. They scroll when they do not fit.
Flickable {
    id: controlsView

    required property PlayerView view

    objectName: "controlsView"
    contentHeight: controls.implicitHeight + Kirigami.Units.largeSpacing * 2
    // What the controls need without the positions of a sequence (they scroll below).
    readonly property real neededHeight: contentHeight
                                         - (stepList.visible ? stepList.height + stepList.Layout.topMargin + controls.spacing : 0)
    // Down to the transport bar, which stays in view.
    readonly property real barHeight: controls.y + transportRow.y + transport.y + transport.height + Kirigami.Units.largeSpacing
    boundsBehavior: Flickable.StopAtBounds
    clip: true
    QQC2.ScrollBar.vertical: QQC2.ScrollBar {}

    // For the page around: the bar for its keys.
    readonly property Item bar: transport

    // The note field while it has the focus (NoteRow), kept in view as the height changes.
    property Item focusedField: null
    function showFocusedField() {
        if (!focusedField || !focusedField.activeFocus) {
            return
        }
        const y = focusedField.mapToItem(controls, 0, 0).y
        contentY = Math.max(0, Math.min(contentHeight - height,
                                        y - height + focusedField.height + Kirigami.Units.largeSpacing))
    }
    onHeightChanged: Qt.callLater(showFocusedField)
    // Tab below the edge (the small player beside the list): the column follows the focus.
    readonly property LookFocusFollow focusFollow: LookFocusFollow { flickable: controlsView }

    ColumnLayout {
        id: controls

        x: Kirigami.Units.largeSpacing
        y: Kirigami.Units.largeSpacing
        width: controlsView.width - Kirigami.Units.largeSpacing * 2
        spacing: Kirigami.Units.largeSpacing

        LookLabel {
            Layout.fillWidth: true
            visible: controlsView.view.compact && !controlsView.view.paneColumns
            objectName: "compactTitle"
            text: controlsView.view.titleText
                  + (controlsView.view.current.jp ? "  " + controlsView.view.current.jp : "")
            strong: true
            wrapMode: Text.Wrap
        }

        LookLabel {
            objectName: "placeText"
            Layout.fillWidth: true
            visible: !controlsView.view.landscape && !controlsView.view.paneColumns && controlsView.view.placeText !== ""
            text: controlsView.view.placeText
            color: Look.disabledTextColor
            wrapMode: Text.Wrap
        }

        // Without a video: the technique's name and what to do (the training goes on).
        LookHint {
            objectName: "noVideoCard"
            Layout.fillWidth: true
            visible: !controlsView.view.hasVideo
            titleText: controlsView.view.titleText
            // No video at all (the higher grades) or one not loaded on this device.
            text: controlsView.view.video === "" ? qsTr("There is no video of this technique. Practise it from memory, then rate it.")
                                    : qsTr("Its video is not on this device. Practise it from memory, then rate it.")
        }

        QQC2.Slider {
            id: timeline

            Layout.fillWidth: true
            visible: controlsView.view.hasVideo && !controlsView.view.landscape
            from: controlsView.view.from
            to: controlsView.view.to > controlsView.view.from ? controlsView.view.to : controlsView.view.from + 1
            value: controlsView.view.position
            onMoved: controlsView.view.moveTo(value)
            Accessible.name: qsTr("Position")

            LookSliderSkin { control: timeline }
        }

        // Beside the list: the neighbours around the bar, the switches after them (the
        // clickdummy's `.trow`). Elsewhere one below the other.
        GridLayout {
            id: transportRow

            Layout.fillWidth: true
            visible: controlsView.view.hasVideo
            columns: controlsView.view.paneColumns ? 4 : 1
            rowSpacing: controls.spacing
            columnSpacing: Kirigami.Units.smallSpacing

            LookToolButton {
                objectName: "panePrevious"
                visible: controlsView.view.paneColumns
                icon.width: Look.unit(18)
                icon.height: Look.unit(18)
                enabled: controlsView.view.index > 0
                icon.name: "media-skip-backward"
                text: qsTr("Previous")
                display: QQC2.AbstractButton.IconOnly
                Accessible.name: qsTr("Previous technique")
                onClicked: controlsView.view.go(-1)
            }
            LookTransportBar {
                id: transport

                objectName: "transportBar"
                Layout.fillWidth: true
                visible: controlsView.view.hasVideo
                Layout.preferredWidth: 0        // wraps in the column instead of widening it
                playing: controlsView.view.playing
                looping: controlsView.view.looping
                speed: controlsView.view.rate
                speedSteps: controlsView.view.tempi
                metronomeVisible: false
                countInVisible: false
                frameStep: true
                positionText: controlsView.view.timeText2
                rewindText: qsTr("Chapter start")
                playText: qsTr("Play")
                pauseText: qsTr("Pause")
                loopText: qsTr("Loop")
                speedText: qsTr("Tempo")
                frameBackText: qsTr("Frame back")
                frameOnText: qsTr("Frame on")
                positionName: qsTr("Position")
                accessibleName: qsTr("Playback")
                onPlayToggled: controlsView.view.togglePlay()
                onLoopToggled: controlsView.view.looping = !controlsView.view.looping
                onSpeedChangeRequested: speed => controlsView.view.setSpeed(speed)
                onRewind: controlsView.view.moveTo(controlsView.view.from)
                onFrameStepRequested: direction => controlsView.view.step(direction)
            }

            LookToolButton {
                objectName: "paneNext"
                visible: controlsView.view.paneColumns
                icon.width: Look.unit(18)
                icon.height: Look.unit(18)
                enabled: controlsView.view.index < controlsView.view.playlist.length - 1
                icon.name: "media-skip-forward"
                text: qsTr("Next")
                display: QQC2.AbstractButton.IconOnly
                Accessible.name: qsTr("Next technique")
                onClicked: controlsView.view.go(1)
            }

            // The player's switches, kept for the next start: sound (always off in slow
            // motion) and the screen staying on while a video plays.
            GridLayout {
                Layout.fillWidth: !controlsView.view.paneColumns
                visible: controlsView.view.hasVideo
                // Upright all three in a row where they fit, else two and one.
                readonly property bool oneRow: {
                    let sum = (visibleChildren.length - 1) * columnSpacing
                    for (const child of visibleChildren) {
                        sum += child.implicitWidth
                    }
                    return sum <= controls.width
                }
                columns: controlsView.view.paneColumns ? 1 : oneRow ? 3 : 2

                PlayerSoundToggle {
                    view: controlsView.view
                    objectName: "soundSwitch"
                }
                PlayerAwakeToggle {
                    view: controlsView.view
                    objectName: "awakeSwitch"
                }
                PlayerSubtitleSwitch {
                    view: controlsView.view
                    text: qsTr("Subtitles")
                }
            }
        }

        // Beside the list two columns (the clickdummy's `.tbelow`): the technique and how
        // it sits, then the notes and the comment. Elsewhere one below the other.
        GridLayout {
            Layout.fillWidth: true
            columns: controlsView.view.paneColumns ? 2 : 1
            columnSpacing: Kirigami.Units.largeSpacing
            rowSpacing: controls.spacing

            ColumnLayout {
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                Layout.alignment: Qt.AlignTop
                spacing: Kirigami.Units.smallSpacing

                LookLabel {
                    objectName: "paneTitle"
                    Layout.fillWidth: true
                    visible: controlsView.view.paneColumns
                    text: controlsView.view.titleText
                          + (controlsView.view.current.jp ? "  " + controlsView.view.current.jp : "")
                    strong: true
                    wrapMode: Text.Wrap
                }
                LookLabel {
                    objectName: "panePlace"
                    Layout.fillWidth: true
                    visible: controlsView.view.paneColumns && controlsView.view.placeText !== ""
                    text: controlsView.view.placeText
                    color: Look.disabledTextColor
                    wrapMode: Text.Wrap
                }
                RatingRow {
                    objectName: "ratingRow"
                    Layout.fillWidth: true
                    entry: controlsView.view.current.id || ""
                    onRated: {
                        if (controlsView.view.training) {
                            controlsView.view.nextOpen()
                        }
                    }
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                Layout.alignment: Qt.AlignTop
                spacing: controls.spacing

                NoteRow {
                    Layout.fillWidth: true
                    entry: controlsView.view.current
                    draft: controlsView.view.noteDraft.text
                    onEdited: text => controlsView.view.editDraft(text)
                    onAddRequested: controlsView.view.saveDraft()
                    onNotesRequested: controlsView.view.notesRequested(controlsView.view.current)
                    // Above the on-screen keyboard: scroll the field into view when it gets the
                    // focus and again when the keyboard opens (the window shrinks: adjustResize).
                    onFieldFocused: field => {
                        controlsView.focusedField = field
                        Qt.callLater(controlsView.showFocusedField)
                    }
                }

                // Beside the list on a tablet the sheet does not open: the comment is here.
                LookButton {
                    objectName: "commentButton"
                    visible: controlsView.view.compact && !!controlsView.view.current.comment
                    icon.name: "documentinfo"
                    text: qsTr("Comment")
                    onClicked: controlsView.view.commentRequested(controlsView.view.current)
                }
            }
        }

        // Short words: both buttons are as wide as they need, and with another font the
        // long ones pushed the whole column past the edge of a 360 px phone.
        RowLayout {
            objectName: "neighbourRow"
            Layout.fillWidth: true
            visible: !controlsView.view.landscape && !controlsView.view.paneColumns

            LookToolButton {
                enabled: controlsView.view.index > 0
                icon.name: "media-skip-backward"
                display: Tablet.tight(controlsView.view.width) ? QQC2.AbstractButton.IconOnly : QQC2.AbstractButton.TextBesideIcon
                text: qsTr("Previous")
                Accessible.name: qsTr("Previous technique")
                onClicked: controlsView.view.go(-1)
            }
            Item {
                Layout.fillWidth: true
            }
            LookToolButton {
                enabled: controlsView.view.index < controlsView.view.playlist.length - 1
                icon.name: "media-skip-forward"
                display: Tablet.tight(controlsView.view.width) ? QQC2.AbstractButton.IconOnly : QQC2.AbstractButton.TextBesideIcon
                text: qsTr("Next")
                Accessible.name: qsTr("Next technique")
                onClicked: controlsView.view.go(1)
            }
        }

        // The training's playlist: numbered, ✓ for the rated ones, a tap jumps there.
        PlayerTrainingList {
            Layout.fillWidth: true
            visible: controlsView.view.training && !controlsView.view.compact
            playlist: controlsView.view.playlist
            current: controlsView.view.index
            practised: controlsView.view.practisedCount
            onChosen: index => controlsView.view.index = index
        }

        // The positions of a sequence (Kamae exercise): beside the list on a tablet no
        // sheet opens, and in the player they go along with the video. Last, so the
        // rating and the way on stay in view; the picture does not give way to them.
        StepList {
            id: stepList

            Layout.fillWidth: true
            Layout.topMargin: Kirigami.Units.largeSpacing
            steps: controlsView.view.current.steps || []
        }
    }
}
