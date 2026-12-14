import QtQuick
import qs.src.services.data
// BarZone — one zone of the bar: its widgets (BarWidgetSpec, from
// features/bar/BarWidgets.qml via the manifest) in a Row, in
// Prefs.data.barLayout's order for the zone, else by defaultOrder.
// The zone is laid out at scale 1 and drawn with localScale (a transform
// around transformOrigin, #79): widgets never multiply their own sizes.
// `scaledWidth` is its width on screen. Widgets still get `localScale` if
// they declare it (e.g. for an image's sourceSize).
Row {
    id: zoneRow

    required property string zone
    property var  widgets:    []
    property real localScale: 1.0
    readonly property real scaledWidth: Math.ceil(implicitWidth * localScale)

    scale: localScale

    readonly property var ordered: {
        const mine = Array.from(widgets).filter(w => w.zone === zone)
        const layout = Prefs.data.barLayout ? Prefs.data.barLayout[zone] : undefined
        if (Array.isArray(layout))
            return layout.map(k => mine.find(w => w.key === k)).filter(w => w !== undefined)
        return mine.sort((a, b) => a.defaultOrder - b.defaultOrder)
    }

    Repeater {
        model: zoneRow.ordered
        delegate: Loader {
            required property var modelData
            // A Row top-aligns its children: center the widgets that ask for it.
            anchors.verticalCenter: modelData.centered ? parent.verticalCenter : undefined
            sourceComponent: modelData.component
            onLoaded: if ("localScale" in item) item.localScale = Qt.binding(() => zoneRow.localScale)
        }
    }
}
