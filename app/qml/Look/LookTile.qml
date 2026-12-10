import QtQuick
import QtQuick.Layouts
import Kante

// A launch tile in a row (the courses page): kanji, name, one line under it. Kante: KanteOptionTile;
// tiles of one row as high as the highest. Under Shinki +shinki/LookTile.qml (ShinkiTile). The start
// menu's tiles are LookBentoTile.
KanteOptionTile {
    Layout.fillHeight: true

    checkable: false
    autoExclusive: false
}
