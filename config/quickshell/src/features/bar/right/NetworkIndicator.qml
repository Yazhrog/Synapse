import QtQuick
import Quickshell
import qs.src.services.network
import qs.src.state
import qs.src.theme
// Network — the bar's network icons: Wi-Fi / ethernet (with connectivity),
// VPN, Bluetooth and hotspot, each opening its tab of the network popup.
// State comes from WifiService, VpnService, BluetoothService and HotspotService.
Item {
    id: root

    implicitWidth:  row.implicitWidth + 6
    implicitHeight: row.implicitHeight

    readonly property string _netIcon: {
        if (WifiService.ethernet) return WifiService.limited ? "󰅢" : ""
        if (WifiService.signal <= 0) return "󰤭"
        if (WifiService.limited) return ""

        if (WifiService.signal > 75) return "󰤨"
        if (WifiService.signal > 50) return "󰤥"
        if (WifiService.signal > 25) return "󰤢"
        return "󰤟"
    }

    readonly property color _netColor: {
        if (!WifiService.ethernet && WifiService.signal <= 0) return Theme.color.alpha(Theme.color.text, 0.28)
        if (WifiService.connectivity === "none")   return Theme.color.danger
        if (WifiService.limited)                   return Theme.color.warning
        return hov.hovered ? Theme.color.accent : Theme.color.text
    }

    // VPN blink
    property real _vpnOpacity: 1.0
    SequentialAnimation on _vpnOpacity {
        running: VpnService.connecting; loops: Animation.Infinite
        NumberAnimation { to: 0.20; duration: Theme.motion.slow; easing.type: Easing.InOutSine }
        NumberAnimation { to: 1.0;  duration: Theme.motion.slow; easing.type: Easing.InOutSine }
    }
    Connections {
        target: VpnService
        function onConnectingChanged() {
            if (!VpnService.connecting) root._vpnOpacity = 1.0
        }
    }

    HoverHandler { id: hov }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: Theme.space.xs

        // WiFi/ethernet icon — opens to wifi tab
        Text {
            id: netIcon
            text:           root._netIcon
            color:          root._netColor
            font.pixelSize: Theme.font.heading
            anchors.verticalCenter: parent.verticalCenter
            Behavior on color { ColorAnimation { duration: Theme.motion.normal } }
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    Popups.networkPage = "wifi"
                    Popups.open("network", QsWindow.window?.screen?.name ?? "")
                }
            }
        }

        // VPN shield — opens to vpn tab
        Text {
            visible:        VpnService.active || VpnService.connecting
            text:           VpnService.connecting ? "󱦚" : "󰦝"
            font.pixelSize: Theme.font.heading
            anchors.verticalCenter: parent.verticalCenter
            opacity:        root._vpnOpacity
            color: VpnService.active ? Theme.color.accent : Theme.color.alpha(Theme.color.accent, 0.70)
            Behavior on color   { ColorAnimation  { duration: Theme.motion.normal } }
            Behavior on opacity { Fade {} }
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    Popups.networkPage = "vpn"
                    Popups.open("network", QsWindow.window?.screen?.name ?? "")
                }
            }
        }

        // Bluetooth — opens to bluetooth tab
        Text {
            visible:        BluetoothService.powered
            text:           BluetoothService.connected ? "󰂱" : "󰂯"
            font.pixelSize: Theme.font.heading
            anchors.verticalCenter: parent.verticalCenter
            color: BluetoothService.connected ? (hov.hovered ? Theme.color.accent : Theme.color.text) : Theme.color.alpha(Theme.color.text, 0.32)
            Behavior on color { ColorAnimation { duration: Theme.motion.normal } }
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    Popups.networkPage = "bluetooth"
                    Popups.open("network", QsWindow.window?.screen?.name ?? "")
                }
            }
        }

        // Hotspot — opens to hotspot tab
        Text {
            visible:        HotspotService.on
            text:           "󰀂"
            font.pixelSize: Theme.font.heading
            anchors.verticalCenter: parent.verticalCenter
            color:          Theme.color.accent
            Behavior on color { ColorAnimation { duration: Theme.motion.normal } }
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    Popups.networkPage = "hotspot"
                    Popups.open("network", QsWindow.window?.screen?.name ?? "")
                }
            }
        }
    }
}
