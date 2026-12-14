import QtQuick
import qs.src.services.data
import qs.src.theme
Text {
    id: clock
    text: ""
    color: clockHov.hovered ? Theme.color.accent : Theme.color.text
    Behavior on color { ColorAnimation { duration: Theme.motion.fast } }
    font.bold: true
    anchors.verticalCenter: parent.verticalCenter
    font.pixelSize: Theme.font.heading

    property int formatMode: 0
    readonly property bool use24h: Prefs.data.use24HourClock
    onUse24hChanged: updateText()

    state: "time"
    states: [
        State {
            name: "time"
            PropertyChanges { target: clock; formatMode: 0 }
        },
        State {
            name: "timeSeconds"
            PropertyChanges { target: clock; formatMode: 1 }
        },
        State {
            name: "date"
            PropertyChanges { target: clock; formatMode: 2 }
        }
    ]

    HoverHandler { id: clockHov }
    MouseArea {
        anchors.fill: parent
        acceptedButtons:     Qt.LeftButton | Qt.RightButton
        onClicked: (mouse) => {
            if (mouse.button === Qt.RightButton) {
                if (clock.state === "time" || clock.state === "timeSeconds") {
                    clock.state = "date"
                } else if (clock.state === "date" || clock.state === "timeSeconds") {
                    clock.state = "time"
                }
            } else {
                if (clock.state === "time"|| clock.state === "date") {
                    clock.state = "timeSeconds"
                } else if (clock.state === "timeSeconds" || clock.state === "date") {
                    clock.state = "time"
                }
            }
            updateText()
        }
    }

    Timer {
        interval: 1000
        running: true
        repeat: true
        onTriggered: updateText()
    }

    function updateText() {
        let now = new Date()
        switch(formatMode) {
            case 0:
                text = Qt.formatDateTime(now, use24h ? "hh:mm" : "h:mm AP")
                break
            case 1:
                text = Qt.formatDateTime(now, use24h ? "hh:mm:ss" : "h:mm:ss AP")
                break
            case 2:
                text = Qt.formatDateTime(now, "dd-MM-yyyy")
                break
        }
    }

    Component.onCompleted: updateText()
}
