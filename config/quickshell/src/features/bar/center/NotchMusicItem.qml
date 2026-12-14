import QtQuick
import QtQuick.Effects
import Quickshell
import qs.src.services.media
import qs.src.state
import qs.src.theme
// NotchMusicItem — the player's round cover art (or ♪) and the cava bars.

Item {
    id: root

    property string artUrl: ""

    readonly property int artSize: 20
    readonly property int artPad:  7

    // The scale the bar is drawn at (the surface's transform): the round
    // mask and the masked art render their layers at it, or they'd be
    // rendered at scale 1 and enlarged (soft edge).
    readonly property real _pixelScale: SurfaceState.scaleFor(QsWindow.window?.screen ?? null)
    readonly property size _layerSize: Qt.size(Math.ceil(artSize * _pixelScale), Math.ceil(artSize * _pixelScale))

    Item {
        x: root.artPad
        anchors.verticalCenter: parent.verticalCenter
        width:  root.artSize
        height: root.artSize

        Rectangle {
            anchors.fill: parent
            radius:       width / 2
            color:        Theme.color.alpha(Theme.color.accent, 0.18)
            border.color: Theme.color.alpha(Theme.color.accent, 0.38)
            border.width: 1
            visible:      root.artUrl === ""
            Text { anchors.centerIn: parent; text: "♪"; font.pixelSize: Theme.font.caption; color: Theme.color.accent }
        }

        Rectangle {
            id: artMask
            anchors.fill:  parent
            radius:        width / 2
            visible:       false
            layer.enabled: true
            layer.textureSize: root._layerSize
        }

        Image {
            anchors.fill: parent
            source:       root.artUrl
            fillMode:     Image.PreserveAspectCrop
            smooth:       true
            cache:        true
            visible:      root.artUrl !== ""
            layer.enabled: true
            layer.textureSize: root._layerSize
            layer.effect: MultiEffect {
                maskEnabled:      true
                maskSource:       artMask
                maskThresholdMin: 0.5
                maskSpreadAtMin:  1.0
            }
        }
    }

    CavaBars {
        id: bars
        visible: CavaService.enabled
        anchors {
            left: parent.left; leftMargin: root.artPad + root.artSize + 5
            right: parent.right; rightMargin: Theme.space.sm
            top: parent.top; bottom: parent.bottom
        }
        bars:       CavaService.bars
        barWidth:   5
        barSpacing: Math.max(1, (width - barWidth * CavaService.barCount) / Math.max(1, CavaService.barCount - 1))
    }
}
