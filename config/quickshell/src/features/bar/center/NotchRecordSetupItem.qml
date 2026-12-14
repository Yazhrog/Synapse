import QtQuick
import qs.src.theme
import qs.src.services.media
// NotchRecordSetupItem — before recording: the capture and audio pills
// (each opens its option strip) and the Record button on the right.

Item {
    Row {
        anchors { fill: parent; leftMargin: Theme.space.md; rightMargin: Theme.space.md }
        spacing: Theme.space.sm

        NotchStripButton {
            id: captureBtn
            strip: "capture"
            icon:  ScreenRecService.captureIcon
            label: ScreenRecService.captureLabel
        }

        NotchStripButton {
            id: audioBtn
            strip: "audio"
            icon:  "🎙"; tintIcon: false
            label: ScreenRecService.audioLabel
        }

        // Flexible spacer
        Item {
            anchors.verticalCenter: parent.verticalCenter
            height: 1
            width:  parent.width - captureBtn.width - audioBtn.width - recBtn.width - parent.spacing * 3
        }

        Rectangle {
            id: recBtn
            anchors.verticalCenter: parent.verticalCenter
            width:  recLabel.implicitWidth + 24
            height: 22
            radius: height / 2
            color:  recH.hovered ? Qt.rgba(0.9, 0.2, 0.2, 0.85) : Qt.rgba(0.8, 0.1, 0.1, 0.7)
            Behavior on color { ColorAnimation { duration: Theme.motion.fast } }
            Row {
                anchors.centerIn: parent
                spacing: Theme.space.sm
                Rectangle {
                    width: 7; height: 7; radius: Theme.radius.sm
                    color: "#ffffff"
                    anchors.verticalCenter: parent.verticalCenter
                }
                Text {
                    id: recLabel
                    text: "Record"
                    font.pixelSize: Theme.font.body; font.weight: Theme.font.medium
                    color: "#ffffff"
                    anchors.verticalCenter: parent.verticalCenter
                }
            }
            HoverHandler { id: recH }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ScreenRecService.startRecording() }
        }
    }
}
