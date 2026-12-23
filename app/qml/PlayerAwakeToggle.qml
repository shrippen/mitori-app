import QtQuick
import Mitori

// The screen stays on while a video plays; kept for the next start.
PlayerToggle {
    id: awake

    checkable: true
    checked: Levels.awake
    icon.name: "brightness-high"
    text: qsTr("Screen on")
    onClicked: Levels.setAwake(Levels.awake ? Levels.Switch.Off : Levels.Switch.On)
}
