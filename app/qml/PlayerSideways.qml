pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Mitori

// Sideways, over the picture (design Kino): the name at the top left with a veil behind it, the
// notes at the top right, the ratings at the right edge and the plate at the foot. All of it
// stays in view; z above the stage so that a tap lands here and not on the picture's gestures.
Item {
    id: sideways

    required property PlayerView view
    readonly property alias plateTop: plate.y

    Rectangle {
        objectName: "kinoVeil"
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        height: kinoHeader.height + 2 * Look.unit(12)
        z: 19
        gradient: Gradient {
            GradientStop { position: 0; color: Qt.alpha(Look.stageColor, Look.plateOpacity) }
            GradientStop { position: 1; color: Qt.alpha(Look.stageColor, 0) }
        }
    }
    RowLayout {
        id: kinoHeader

        objectName: "kinoHeader"
        anchors.left: parent.left
        anchors.right: kinoNotes.left
        anchors.top: parent.top
        anchors.margins: Look.unit(12)
        spacing: Look.unit(12)
        z: 20

        PlayerRailButton {
            objectName: "railBack"
            symbol: sideways.view.leaveSymbol
            text: sideways.view.leaveText
            onClicked: sideways.view.leave()
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0

            RowLayout {
                Layout.fillWidth: true
                spacing: Look.unit(10)

                LookLabel {
                    objectName: "kinoName"
                    // Of the page: the row's own width would feed back into its layout.
                    Layout.maximumWidth: sideways.view.current.jp ? sideways.view.width * 0.5 : sideways.view.width
                    elide: Text.ElideRight
                    text: sideways.view.titleText
                    color: Look.stageTextColor
                    font: Look.sheetTitleFont
                }
                LookLabel {
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                    text: sideways.view.current.jp || ""
                    font: Look.japaneseFont(Look.defaultFont)
                    color: Look.stageTextColor
                    opacity: 0.7
                }
            }
            LookLabel {
                Layout.fillWidth: true
                visible: sideways.view.placeText !== ""
                elide: Text.ElideRight
                text: sideways.view.placeText
                color: Look.stageTextColor
                opacity: 0.7
            }
        }
    }
    PlayerNotesButton {
        view: sideways.view
        id: kinoNotes

        objectName: "kinoNotesButton"
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: Look.unit(12)
        z: 20
    }

    // The ratings between the notes button and the plate: the buttons shrink on a short phone.
    Item {
        id: ratingArea

        objectName: "ratingArea"
        anchors.right: parent.right
        anchors.top: kinoNotes.bottom
        anchors.bottom: plate.top
        anchors.margins: Look.unit(6)
        anchors.rightMargin: Look.unit(12)
        width: ratingColumn.width
        z: 20

        PlayerRatingBar {
            view: sideways.view
            id: ratingColumn

            objectName: "ratingColumn"
            vertical: true
            anchors.verticalCenter: parent.verticalCenter
            anchors.right: parent.right
            buttonHeight: Math.max(sideways.view.touch, Math.min(Look.unit(64), (ratingArea.height - 3 * rowSpacing) / 4))
        }
    }

    // The plate: the timeline with its marks, then time | tempo | transport | switches | next.
    Rectangle {
        id: plate

        objectName: "plate"
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: plateColumn.implicitHeight + 2 * Look.unit(10)
        color: Qt.alpha(Look.stageColor, 0.8)
        z: 20

        ColumnLayout {
            id: plateColumn

            anchors.fill: parent
            anchors.margins: Look.unit(10)
            anchors.leftMargin: Look.unit(14)
            anchors.rightMargin: Look.unit(14)
            spacing: Look.unit(4)

            PlayerScrub {
                view: sideways.view
                objectName: "railTimeline"
                Layout.fillWidth: true
                Layout.preferredHeight: Look.unit(20)
            }
            RowLayout {
                Layout.fillWidth: true
                spacing: Look.unit(4)

                LookLabel {
                    objectName: "plateTime"
                    Layout.minimumWidth: Look.unit(96)
                    text: sideways.view.timeText2
                    color: Look.stageTextColor
                }
                Item {
                    Layout.fillWidth: true
                }
                PlayerTempoRow {
                    view: sideways.view
                    objectName: "plateTempo"
                }
                Item {
                    Layout.fillWidth: true
                }
                PlayerRailButton {
                    objectName: "railFrameBack"
                    symbol: "go-previous"
                    text: qsTr("Frame back")
                    onClicked: sideways.view.step(-1)
                }
                PlayerPlayButton {
                    view: sideways.view
                    objectName: "railPlay"
                    Layout.preferredWidth: Look.unit(48)
                    Layout.preferredHeight: Look.unit(48)
                }
                PlayerRailButton {
                    objectName: "railFrameOn"
                    symbol: "go-next"
                    text: qsTr("Frame on")
                    onClicked: sideways.view.step(1)
                }
                PlayerRailButton {
                    objectName: "plateBack2s"
                    // The double tap does the same: not on a narrow plate, where the rest needs the room.
                    visible: sideways.view.width >= Look.unit(900)
                    symbol: "media-seek-backward"
                    text: qsTr("2 s back")
                    onClicked: sideways.view.jump(-sideways.view.jumpMs)
                }
                PlayerRailButton {
                    objectName: "plateOn2s"
                    // The double tap does the same: not on a narrow plate, where the rest needs the room.
                    visible: sideways.view.width >= Look.unit(900)
                    symbol: "media-seek-forward"
                    text: qsTr("2 s on")
                    onClicked: sideways.view.jump(sideways.view.jumpMs)
                }
                Item {
                    Layout.fillWidth: true
                }
                PlayerToggle {
                    view: sideways.view
                    objectName: "railLoop"
                    onStage: true
                    focusPolicy: Qt.TabFocus
                    icon.name: "media-playlist-repeat"
                    Accessible.name: qsTr("Loop")
                    checkable: false
                    checked: sideways.view.looping
                    onClicked: sideways.view.looping = !sideways.view.looping
                }
                PlayerSubtitleSwitch {
                    view: sideways.view
                    onStage: true
                    focusPolicy: Qt.TabFocus
                }
                PlayerSoundToggle {
                    view: sideways.view
                    objectName: "plateSound"
                    onStage: true
                    focusPolicy: Qt.TabFocus
                    text: ""
                    Accessible.name: sideways.view.rate < 1 ? qsTr("Silent in slow motion") : qsTr("Sound")
                }
                PlayerAwakeToggle {
                    view: sideways.view
                    objectName: "plateAwake"
                    onStage: true
                    focusPolicy: Qt.TabFocus
                    text: ""
                    Accessible.name: qsTr("Screen on")
                }
                // Not in full screen, which has its own way out (the back button).
                PlayerRailButton {
                    objectName: "plateFull"
                    visible: !sideways.view.big
                    symbol: "view-fullscreen"
                    text: qsTr("Full screen")
                    onClicked: sideways.view.bigRequested()
                }
                Item {
                    Layout.fillWidth: true
                }
                PlayerRailButton {
                    objectName: "plateNext"
                    enabled: sideways.view.index < sideways.view.playlist.length - 1
                    symbol: "media-skip-forward"
                    text: qsTr("Next technique")
                    onClicked: sideways.view.go(1)
                }
            }
        }
    }
}
