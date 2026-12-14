import QtQuick
import Quickshell
import qs.src.services.media
import qs.src.services.system
import qs.src.theme
// QuickControlContent — the volume and brightness sliders of the Quick
// Controls OSD, with the default sink; brightness comes from BrightnessService.
// Hosted by the right-center region of DynamicSurface.
Item {
    id: root

    // Poll brightness fast while shown, so the slider follows the keys.
    property bool fastPoll: false

    // ── Audio State ───────────────────────────────────────────────────────────
    readonly property var sink: AudioService.sink

    Binding {
        target: BrightnessService; property: "fastPoll"
        value: true; when: root.fastPoll
    }

    // ── Sliders Layout ────────────────────────────────────────────────
    Row {
        anchors.fill: parent
        spacing: Theme.space.md

        // Audio Slider
        ChannelColumn {
            icon: {
                if (!root.sink?.ready)            return "󰕾"
                if (root.sink.audio.muted)        return "󰖁"
                if (root.sink.audio.volume > 0.6) return "󰕾"
                if (root.sink.audio.volume > 0.2) return "󰖀"
                return "󰕿"
            }
            value:  root.sink?.ready ? root.sink.audio.volume : 0
            muted:  root.sink?.audio.muted ?? false
            active: root.sink?.ready ?? false

            onVolumeChanged: function(v) {
                AudioService.setVolume(v)
            }
            onMuteToggled: {
                AudioService.toggleMute()
            }
        }

        // Brightness Slider
        ChannelColumn {
            icon:   "󰃠"
            value:  BrightnessService.value
            muted:  false
            active: true

            onVolumeChanged: function(v) {
                BrightnessService.set(v)
            }
        }
    }

    // ── Reusable ChannelColumn Component ──────────────────────────────────────
    component ChannelColumn: Item {
        id: col

        property string label:  ""
        property string icon:   ""
        property real   value:  0.0
        property bool   muted:  false
        property bool   active: false

        readonly property int trackHeight: 180
        readonly property int barW:        22
        readonly property int thumbD:      barW - 6

        signal volumeChanged(real value)
        signal muteToggled()

        implicitWidth:  inner.implicitWidth
        implicitHeight: inner.implicitHeight

        readonly property string pctText: active ? Math.round(value * 100) + "%" : "--%"

        Column {
            id: inner
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: Theme.space.lg

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text:           col.pctText
                color:          col.muted ? Theme.color.alpha(Theme.color.text, 0.25) : Theme.color.text
                font.pixelSize: Theme.font.title
                font.bold:      true
                Behavior on color { ColorAnimation { duration: Theme.motion.fast } }
            }

            Item {
                anchors.horizontalCenter: parent.horizontalCenter
                width:  col.barW
                height: col.trackHeight

                Rectangle {
                    id: track
                    anchors.fill: parent
                    radius: width / 2
                    color:  Theme.color.fillHover

                    // Fill bar
                    Rectangle {
                        anchors { bottom: parent.bottom; left: parent.left; right: parent.right }
                        height: Math.max(radius * 2, parent.height * col.value)
                        radius: parent.radius
                        color:  col.muted ? Theme.color.alpha(Theme.color.text, 0.15) : Theme.color.accent
                        Behavior on color  { ColorAnimation  { duration: Theme.motion.fast } }
                        Behavior on height { NumberAnimation { duration: Theme.motion.instant; easing.type: Theme.motion.standard } }
                    }

                    // Thumb
                    Rectangle {
                        id: thumb
                        anchors.horizontalCenter: parent.horizontalCenter
                        width:  col.thumbD
                        height: width
                        radius: width / 2
                        color:  col.muted ? Theme.color.alpha(Theme.color.text, 0.3) : "#ffffff"
                        y: {
                            var travel = track.height - height
                            return Math.max(0, Math.min(travel, (1.0 - col.value) * travel))
                        }
                        Behavior on color { ColorAnimation { duration: Theme.motion.fast } }
                    }

                    // Drag to change value
                    MouseArea {
                        anchors.fill: parent
                        cursorShape:  Qt.SizeVerCursor
                        function calc(my) {
                            var travel = track.height - thumb.height
                            return Math.max(0.0, Math.min(1.0, 1.0 - (my - thumb.height / 2) / travel))
                        }
                        onPressed:         col.volumeChanged(calc(mouseY))
                        onPositionChanged: if (pressed) col.volumeChanged(calc(mouseY))
                    }

                    // Scroll wheel to change value
                    WheelHandler {
                        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                        onWheel: function(event) {
                            var step = 0.05
                            var delta = event.angleDelta.y > 0 ? step : -step
                            col.volumeChanged(Math.max(0.0, Math.min(1.0, col.value + delta)))
                        }
                    }
                }
            }

            // Icon & Mute Toggle
            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                width:  col.barW + 16
                height: 28
                radius: Theme.radius.card
                color:  col.muted
                            ? Theme.color.alpha(Theme.color.accent, 0.2)
                            : Theme.color.alpha(Theme.color.text, 0.06)
                Behavior on color { ColorAnimation { duration: Theme.motion.fast } }

                Text {
                    anchors.centerIn: parent
                    text:           col.icon
                    font.pixelSize: Theme.font.heading
                    color:          col.muted ? Theme.color.accent : Theme.color.alpha(Theme.color.text, 0.55)
                    Behavior on color { ColorAnimation { duration: Theme.motion.fast } }
                }

                Rectangle {
                    anchors.fill: parent; radius: parent.radius
                    color: muteHov.hovered ? Theme.color.surfaceRaised : "transparent"
                    Behavior on color { ColorAnimation { duration: Theme.motion.fast } }
                }
                HoverHandler { id: muteHov; cursorShape: Qt.PointingHandCursor }
                MouseArea { anchors.fill: parent; onClicked: col.muteToggled()}
            }

            // Label
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text:            col.label
                color:           Theme.color.alpha(Theme.color.text, 0.3)
                font.pixelSize:  Theme.font.small
                font.capitalization: Font.AllUppercase
                font.letterSpacing: 1
                elide:           Text.ElideRight
                width:           col.barW + 50
                horizontalAlignment: Text.AlignHCenter
            }
        }
    }
}
