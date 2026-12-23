import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import Mitori
import "technique.js" as Technique

// The player's picture, in every arrangement: the video without its black bars (the stage clips
// them), the subtitles, the name beside the list, the gestures and the way into full screen.
Item {
    id: stage

    objectName: "stage"
    required property PlayerView view
    // The top of the plate that lies over the picture's foot sideways, in the view's coordinates.
    required property real footTop
    readonly property alias output: output
    readonly property real ratio: stage.view.shot.ratio

    Rectangle {
        anchors.fill: parent
        color: Look.stageColor
    }

    Item {
        id: picture

        anchors.centerIn: parent
        width: Math.min(parent.width, parent.height * stage.ratio)
        height: width / stage.ratio
        clip: true

        VideoPicture {
            id: output

            crop: stage.view.shot.crop
        }

        // The subtitle at the foot of the visible picture (this item is it: the bars are
        // clipped). The text on a plate of the stage's ground, so that it reads on any frame.
        // Sideways the plate lies over the picture's foot; upright the full-screen button lies
        // at its corner: the subtitles keep clear of both.
        SubtitleTrack {
            id: subtitle

            objectName: "subtitleTrack"
            source: stage.view.subtitleLanguage !== "" ? stage.view.subtitleTracks.find(t => t.language === stage.view.subtitleLanguage)?.source ?? "" : ""
            position: stage.view.position
        }
        Rectangle {
            id: subtitlePlate

            objectName: "subtitlePlate"
            readonly property real inset: Look.unit(8)
            readonly property real corner: fullButton.visible ? fullButton.width + Look.unit(16) : 0
            visible: subtitle.text !== ""
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            // Sideways above the plate, which covers the foot of the picture.
            anchors.bottomMargin: stage.view.landscape ? Math.max(Look.unit(10), stage.y + picture.y + picture.height - stage.footTop + Look.unit(10))
                                                 : Look.unit(10)
            width: Math.min(subtitleText.implicitWidth, maxWidth - 2 * inset) + 2 * inset
            height: subtitleText.height + 2 * inset
            readonly property real maxWidth: Math.min(parent.width * 0.9, parent.width - 2 * corner)
            color: Qt.alpha(Look.stageColor, Look.plateOpacity)

            LookLabel {
                id: subtitleText

                objectName: "subtitleText"
                x: subtitlePlate.inset
                y: subtitlePlate.inset
                width: subtitlePlate.width - 2 * subtitlePlate.inset
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.Wrap
                text: subtitle.text
                color: Look.stageTextColor
                font.pixelSize: Math.max(stage.view.subtitleMinPixels, subtitlePlate.parent.height * stage.view.subtitleShare)
                                * Videos.subtitleScale
            }
        }
    }

    LookLabel {
        objectName: "railTitle"
        // The small player has it on the picture too (the clickdummy's `.qname`).
        visible: stage.view.paneColumns && stage.view.hasVideo
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.margins: Kirigami.Units.largeSpacing
        text: stage.view.titleText + (!stage.view.compact && stage.view.current.attack ? "  ·  " + Technique.attack(stage.view.current) : "")
        color: Look.stageTextColor
        style: Text.Outline
        styleColor: Look.stageColor
    }

    // What the double tap did, on the side that was tapped (the clickdummy).
    Rectangle {
        objectName: "jumpHintArea"

        anchors.top: parent.top
        anchors.bottom: parent.bottom
        width: parent.width / 2
        x: stage.view.jumpRight ? parent.width / 2 : 0
        visible: opacity > 0
        color: Look.stageColor
        opacity: stage.view.jumpHint !== "" ? 0.45 : 0
        Behavior on opacity { NumberAnimation { duration: Look.stateDuration } }
        z: 4
    }
    LookLabel {
        objectName: "jumpHintText"

        anchors.verticalCenter: parent.verticalCenter
        x: (parent.width / 2 - width) / 2 + (stage.view.jumpRight ? parent.width / 2 : 0)
        visible: opacity > 0
        opacity: stage.view.jumpHint !== "" ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Look.stateDuration } }
        text: stage.view.jumpRight ? stage.view.jumpForward : stage.view.jumpBack     // stays while it fades out
        color: Look.stageTextColor
        strong: true
        z: 5
    }

    ColumnLayout {
        objectName: "levelShown"
        anchors.centerIn: parent
        width: Math.min(parent.width / 2, Kirigami.Units.gridUnit * 12)
        visible: swipe.active && value >= 0
        readonly property real value: swipe.level === Levels.Level.Brightness ? Levels.brightness : Levels.volume

        LookLabel {
            Layout.alignment: Qt.AlignHCenter
            text: (swipe.level === Levels.Level.Brightness ? qsTr("Brightness %1 %") : qsTr("Volume %1 %"))
                  .arg(Math.round(parent.value * 100))
            color: Look.stageTextColor
            style: Text.Outline
            styleColor: Look.stageColor
        }
        LookProgressBar {
            Layout.fillWidth: true
            value: parent.value
        }
    }

    // The gestures above the picture: they take the events, the picture would swallow
    // them (the swipe on the picture changes the brightness and the volume). Both handlers
    // in one item: they share the events (the tap and the swipe must not fight).
    Item {
        anchors.fill: parent
        z: 10

        TapHandler {
            onTapped: stage.view.togglePlay()
            onDoubleTapped: (eventPoint, button) => {
                const right = eventPoint.position.x >= stage.width / 2
                stage.view.showJump(right)
                stage.view.jump(right ? stage.view.jumpMs : -stage.view.jumpMs)
            }
        }

        // Swipe: brightness (left half) or volume (right half), shown while the finger moves.
        DragHandler {
            id: swipe

            property int level: Levels.Level.Brightness
            property real lastY: 0

            target: null
            xAxis.enabled: false
            onActiveChanged: {
                if (!active) {
                    return
                }
                Levels.refresh()
                level = centroid.pressPosition.x < stage.width / 2 ? Levels.Level.Brightness : Levels.Level.Volume
                lastY = 0
            }
            onTranslationChanged: {
                if (!active) {
                    return
                }
                const dy = translation.y - lastY
                lastY = translation.y
                Levels.change(level, -dy / stage.height)
            }
        }
    }

    // Into full screen (the clickdummy's `.fs`); sideways the plate has the button.
    PlayerRailButton {
        id: fullButton

        objectName: "fullButton"

        visible: !stage.view.big && !stage.view.landscape
        z: 11
        anchors.right: parent.right
        anchors.margins: Look.unit(8)
        y: parent.height - height - Look.unit(8)
        symbol: "view-fullscreen"
        text: qsTr("Full screen")
        onClicked: stage.view.bigRequested()

        Rectangle {
            anchors.fill: parent
            z: -1
            color: Look.stageColor
            opacity: 0.45
        }
    }
}
