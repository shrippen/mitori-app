import QtQuick
import Mitori

// One of a few short names, as the disciplines: segments side by side, or where they do not fit (a
// phone at twice the scale) a drop-down. Interface as LookSegmented. In a LookSettingRow, which takes
// its control's own width, it needs a `width` no wider than the row.
FocusScope {
    id: choice

    property var model: Programme.disciplines.map(d => Programme.shortName(d.id))
    property int currentIndex: 0
    property string label: qsTr("Discipline")
    readonly property bool fits: segments.implicitWidth <= width
    signal activated(int index)

    implicitWidth: segments.implicitWidth
    implicitHeight: fits ? segments.implicitHeight : box.implicitHeight

    LookSegmented {
        id: segments

        anchors.fill: parent
        visible: choice.fits
        focus: visible
        model: choice.model
        currentIndex: choice.currentIndex
        Accessible.name: choice.label
        onActivated: index => {
            choice.activated(index)
            segments.currentIndex = Qt.binding(() => choice.currentIndex)   // its own pick broke it
        }
    }
    LookComboBox {
        id: box

        anchors.fill: parent
        visible: !choice.fits
        focus: visible
        model: choice.model
        currentIndex: choice.currentIndex
        Accessible.name: choice.label
        onActivated: index => {
            choice.activated(index)
            box.currentIndex = Qt.binding(() => choice.currentIndex)    // as above
        }
    }
}
