pragma ComponentBehavior: Bound

import QtQuick
import Mitori

// The four tempi as a row of fields (25, 50, 75, 100 %), the one in use filled.
Row {
    id: row

    required property PlayerView view

    spacing: Look.unit(4)

    Repeater {
        model: row.view.tempi

        PlayerToggle {
            required property real modelData

            view: row.view
            onStage: true
            checkable: false
            focusPolicy: Qt.TabFocus    // Space stays with the player
            checked: row.view.rate === modelData
            leftPadding: Look.unit(6)
            rightPadding: Look.unit(6)
            text: String(Math.round(modelData * 100))
            Accessible.name: qsTr("Tempo %1 %").arg(Math.round(modelData * 100))
            onClicked: row.view.setSpeed(modelData)
        }
    }
}
