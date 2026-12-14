import QtQuick
import qs.src.theme
// NotchGlyphButton — a bare 16 px icon button (play / pause, reset) that
// turns accent on hover.

Text {
    id: root
    signal clicked()

    font.pixelSize: Theme.font.heading
    color: _hov.hovered ? Theme.color.accent : Theme.color.text
    HoverHandler { id: _hov }
    MouseArea {
        anchors.fill: parent
        cursorShape:  Qt.PointingHandCursor
        onClicked:    root.clicked()
    }
}
