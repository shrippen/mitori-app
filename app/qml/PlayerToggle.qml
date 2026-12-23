import QtQuick
import Mitori

// A switch of the player: in Kino the size of a finger.
LookToggle {
    id: toggle

    required property PlayerView view

    implicitHeight: toggle.view.kino ? toggle.view.touch : Look.unit(34)
    implicitWidth: Math.max(toggle.view.kino ? toggle.view.touch : 0, contentItem.implicitWidth + leftPadding + rightPadding)
}
