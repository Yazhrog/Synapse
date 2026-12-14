import QtQuick
import Quickshell
import qs.src.services.data
import qs.src.services.media
import qs.src.state
import qs.src.theme
Item {
    id: root

    // Always show the percentage beside the icon; otherwise only on hover.
    property bool showPercentage: Prefs.data.alwaysShowVolumePercentage

    implicitWidth:  row.implicitWidth + 6
    implicitHeight: row.implicitHeight

    readonly property var sink: AudioService.sink

    readonly property string icon: {
        if (!sink?.ready)            return "󰕾"
        if (sink.audio.muted)        return "󰝟"
        if (sink.audio.volume > 0.6) return "󰕾"
        if (sink.audio.volume > 0.2) return "󰖀"
        return "󰕿"
    }

    readonly property int pct: sink?.ready ? Math.round(sink.audio.volume * 100) : 0

    HoverHandler {
        id: hov
    }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: Theme.space.xs

        Text {
            id: iconText
            text:           root.icon
            color:          hov.hovered ? Theme.color.accent : Theme.color.text
            font.pixelSize: Theme.font.heading
            anchors.verticalCenter: parent.verticalCenter
            Behavior on color { ColorAnimation { duration: Theme.motion.fast } }
        }

        Item {
            id: pctWrapper
            property bool show: root.showPercentage || hov.hovered
            implicitWidth: show ? pctText.implicitWidth + 2 : 0
            implicitHeight: pctText.implicitHeight
            clip: true
            anchors.verticalCenter: parent.verticalCenter
            Behavior on implicitWidth { NumberAnimation { duration: Theme.motion.slow; easing.type: Theme.motion.emphasized } }
        
            Text {
                id: pctText
                text:           root.pct + "%"
                color:          hov.hovered ? Theme.color.accent : Theme.color.text
                font.pixelSize: Theme.font.bodyLarge
                anchors.verticalCenter: parent.verticalCenter
                Behavior on color { ColorAnimation { duration: Theme.motion.fast } }
            }
        }
    }

    MouseArea {
        anchors.fill:        parent
        acceptedButtons:     Qt.LeftButton | Qt.RightButton

        onClicked: function(mouse) {
            if (mouse.button === Qt.RightButton) {
                AudioService.toggleMute()
            } else {
                Popups.toggle("audio", QsWindow.window?.screen?.name ?? "")
            }
        }
    }
}
