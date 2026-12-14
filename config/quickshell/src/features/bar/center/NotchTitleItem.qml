import QtQuick
import qs.src.services.desktop
import qs.src.theme
// NotchTitleItem — the focused app's name (ActiveWindowService).

Text {
    text:  ActiveWindowService.title
    color: Theme.color.text
    font.pixelSize: Theme.font.title
    verticalAlignment:   Text.AlignVCenter
    horizontalAlignment: Text.AlignHCenter
    elide: Text.ElideRight
}
