import QtQuick
import qs.src.services.media
import qs.src.theme
// SurfaceRecOptions — the screen-recording options (capture / audio) of a
// DynamicSurface, hanging under the center notch. This item is their extent
// on screen (the input mask and the click shield read it); the content
// inside is written at scale 1 and drawn with the surface's localScale.

Item {
    id: rec

    // The DynamicSurface: manifest, notch bottom, scale
    required property var surface

    // Hangs just under the bar, aligned with the button that opened it
    // (like the other dropdowns), one pill gap below the notch.
    x:       Math.min(ScreenRecService.popupTargetX, surface.width - width - surface.px(Theme.frame.pillGap))
    y:       surface.notchBottom + surface.px(Theme.frame.pillGap)
    width:   Math.ceil(content.width * surface.localScale)
    height:  Math.ceil(content.height * surface.localScale)
    visible: ScreenRecService.openStrip !== "" && ScreenRecService.popupTargetScreen === surface.screenName

    Loader {
        id: content
        width:  item ? item.implicitWidth : 0
        height: item ? item.implicitHeight : 0
        scale:  rec.surface.localScale
        transformOrigin: Item.TopLeft
        sourceComponent: rec.surface.manifest ? rec.surface.manifest.recordingOptions : null
    }

    HoverHandler {
        onHoveredChanged: {
            if (hovered) ScreenRecService.keepStripOpen()
            else         ScreenRecService.scheduleStripClose()
        }
    }
}
