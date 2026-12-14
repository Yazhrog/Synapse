import QtQuick
import qs.src.services.media
import qs.src.theme
// NotchRecordActiveItem — while recording: pulsing dot and elapsed time on
// the left, the audio level in the middle, discard and stop on the right.

Item {
    // Left: dot + timer, anchored left
    Row {
        anchors {
            left:           parent.left
            leftMargin:    Theme.space.lg
            verticalCenter: parent.verticalCenter
        }
        spacing: Theme.space.md

        // Pulsing red dot
        Rectangle {
            width:  8; height: 8; radius: Theme.radius.sm
            color:  Theme.color.danger
            anchors.verticalCenter: parent.verticalCenter
            SequentialAnimation on opacity {
                running: ScreenRecService.recording
                loops:   Animation.Infinite
                NumberAnimation { to: 0.25; duration: Theme.motion.slow; easing.type: Easing.InOutSine }
                NumberAnimation { to: 1.0;  duration: Theme.motion.slow; easing.type: Easing.InOutSine }
            }
        }

        // Elapsed time
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text:           ScreenRecService.elapsedDisplay
            font.pixelSize: Theme.font.title; font.weight: Theme.font.bold
            font.family:    Theme.font.icon
            color:          Theme.color.text
        }
    }

    // Center: the recording's audio level
    CavaBars {
        anchors.centerIn: parent
        width:  44
        height: 20
        bars:       ScreenRecService.audioBars
        barWidth:   4
        barSpacing: Math.max(1, (width - barWidth * 12) / 5)
        tint:       Qt.rgba(0.95, 0.3, 0.3, 1)
        minAlpha:   0.30
        muted:      !(ScreenRecService.audioMic || ScreenRecService.audioSystem)
    }

    // Right: trash + stop, anchored right
    Row {
        anchors {
            right:          parent.right
            rightMargin:    Theme.space.lg
            verticalCenter: parent.verticalCenter
        }
        spacing: Theme.radius.notch / 2

        // Discard button
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: 22; height: 22; radius: Theme.radius.md
            color: recDiscardH.hovered
            ? Theme.color.fillPressed
            : Theme.color.surfaceRaised
            Behavior on color { ColorAnimation { duration: Theme.motion.fast } }
            Text {
                anchors.centerIn: parent
                text:           "󰩺"
                font.pixelSize: Theme.font.body
                color:          recDiscardH.hovered
                ? Qt.rgba(1, 0.4, 0.4, 1.0)
                : Theme.color.alpha(Theme.color.text, 0.4)
                Behavior on color { ColorAnimation { duration: Theme.motion.fast } }
            }
            HoverHandler { id: recDiscardH }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ScreenRecService.discardRecording() }
        }

        // Stop button
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: 22; height: 22; radius: Theme.radius.md
            color: recStopH.hovered
            ? Qt.rgba(0.9, 0.2, 0.2, 0.55)
            : Qt.rgba(0.8, 0.1, 0.1, 0.32)
            Behavior on color { ColorAnimation { duration: Theme.motion.fast } }
            Text {
                anchors.centerIn: parent
                text:           "⏹"
                font.pixelSize: Theme.font.small
                color:          "#ff9999"
            }
            HoverHandler { id: recStopH }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ScreenRecService.stopRecording() }
        }
    }
}
