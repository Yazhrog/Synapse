import QtQuick
import Quickshell
import qs.src.services.media
import qs.src.theme
// NotchStripButton — a record-setup pill (capture mode, audio source).
// Hovering opens its option strip under the notch (ScreenRecService);
// leaving schedules it to close.

Item {
    id: root

    property string strip: ""      // "capture" | "audio"
    property string icon:  ""
    property string label: ""
    // Emoji icons keep their own colours
    property bool   tintIcon: true

    readonly property bool open: ScreenRecService.openStrip === strip

    anchors.verticalCenter: parent ? parent.verticalCenter : undefined
    width:  row.implicitWidth + 14
    height: 22

    Rectangle {
        anchors.fill: parent
        radius:       height / 2
        color: root.open
            ? Theme.color.alpha(Theme.color.accent, 0.15)
            : hov.hovered ? Theme.color.fillHover : Theme.color.fillSubtle
        border.color: root.open
            ? Theme.color.alpha(Theme.color.accent, 0.3)
            : Theme.color.alpha(Theme.color.text, 0.1)
        border.width: 1
        Behavior on color        { ColorAnimation { duration: Theme.motion.fast } }
        Behavior on border.color { ColorAnimation { duration: Theme.motion.fast } }
    }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: Theme.space.sm
        Text {
            text: root.icon
            font.pixelSize: root.tintIcon ? 13 : 12
            color: root.open ? Theme.color.accent : Theme.color.alpha(Theme.color.text, 0.7)
            anchors.verticalCenter: parent.verticalCenter
            Behavior on color { ColorAnimation { duration: Theme.motion.fast } }
        }
        Text {
            text: root.label
            font.pixelSize: Theme.font.body
            color: root.open ? Theme.color.accent : Theme.color.alpha(Theme.color.text, 0.7)
            anchors.verticalCenter: parent.verticalCenter
            Behavior on color { ColorAnimation { duration: Theme.motion.fast } }
        }
        Text {
            text: "▾"; font.pixelSize: Theme.font.caption
            color: Theme.color.alpha(Theme.color.text, 0.35)
            anchors.verticalCenter: parent.verticalCenter
        }
    }

    HoverHandler {
        id: hov
        onHoveredChanged: {
            if (hovered) {
                var pos = root.mapToItem(null, 0, 0)
                ScreenRecService.popupTargetX      = pos.x
                ScreenRecService.popupTargetScreen = QsWindow.window?.screen?.name ?? ""
                ScreenRecService.popupTargetWidth  = root.width
                ScreenRecService.openStrip = root.strip
                ScreenRecService.keepStripOpen()
            } else {
                ScreenRecService.scheduleStripClose()
            }
        }
    }
}
