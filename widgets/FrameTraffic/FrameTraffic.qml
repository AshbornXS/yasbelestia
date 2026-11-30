pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Yasb
import Yasb.Bar
import Yasb.Themes

// Download and upload speed stacked for a vertical bar, each as a short number such as 1.2M. The full speeds, this
// session's totals and the adapter show in the bar's shared panel.
Item {
    id: traffic

    required property BarBase bar
    readonly property Theme theme: bar.theme

    // The adapter to follow, by name, or auto for the one that carries the internet
    property string interfaceName: "auto"
    property int updateInterval: 1000
    // bits or bytes
    property string speedUnit: "bits"
    property color textColor: theme.colors.text
    property color secondaryColor: theme.colors.textSecondary
    property color downloadColor: theme.colors.accent
    property color uploadColor: theme.colors.success
    property font valueFont
    valueFont.family: theme.bar.font.family
    valueFont.pixelSize: 10
    valueFont.weight: 600
    property font popupFont
    popupFont.family: theme.popup.font.family
    popupFont.pixelSize: 12

    readonly property var info: monitor.data
    readonly property bool bits: speedUnit !== "bytes"

    // The speed in a few characters: 0, 850K, 1.2M, 12M
    function shortSpeed(bytesPerSecond: real): string {
        const base = bits ? 1000 : 1024
        let value = Math.max(0, bytesPerSecond) * (bits ? 8 : 1)
        let unit = 0
        const units = ["", "K", "M", "G", "T"]
        while (value >= base && unit < units.length - 1) {
            value /= base
            ++unit
        }
        if (value < 1 && unit === 0)
            return "0"
        return `${value < 10 && unit > 0 ? value.toFixed(1) : Math.round(value)}${units[unit]}`
    }

    function speed(bytesPerSecond: real): string {
        const base = bits ? 1000 : 1024
        const units = bits ? ["bps", "Kbps", "Mbps", "Gbps", "Tbps"] : ["B/s", "KiB/s", "MiB/s", "GiB/s", "TiB/s"]
        let value = Math.max(0, bytesPerSecond) * (bits ? 8 : 1)
        let unit = 0
        while (value >= base && unit < units.length - 1) {
            value /= base
            ++unit
        }
        return `${value === 0 ? "0" : value.toFixed(1)} ${units[unit]}`
    }

    function dataSize(bytes: real): string {
        const units = ["B", "KiB", "MiB", "GiB", "TiB"]
        let value = Math.max(0, bytes)
        let unit = 0
        while (value >= 1024 && unit < units.length - 1) {
            value /= 1024
            ++unit
        }
        return `${unit === 0 ? Math.floor(value) : value.toFixed(1)} ${units[unit]}`
    }

    property Component popout: Component {
        ColumnLayout {
            spacing: 6

            Text {
                text: traffic.info.connected ? (traffic.info.profileName || traffic.info.adapterName) : qsTr("Not connected")
                color: traffic.secondaryColor
                font.family: traffic.popupFont.family
                font.pixelSize: 12
            }

            RowLayout {
                spacing: 18

                ColumnLayout {
                    spacing: 0

                    Text {
                        text: qsTr("Download")
                        color: traffic.downloadColor
                        font.family: traffic.popupFont.family
                        font.pixelSize: 11
                    }

                    Text {
                        text: traffic.speed(traffic.info.downloadRate)
                        color: traffic.textColor
                        font.family: traffic.popupFont.family
                        font.pixelSize: 20
                        font.weight: 600
                    }
                }

                ColumnLayout {
                    spacing: 0

                    Text {
                        text: qsTr("Upload")
                        color: traffic.uploadColor
                        font.family: traffic.popupFont.family
                        font.pixelSize: 11
                    }

                    Text {
                        text: traffic.speed(traffic.info.uploadRate)
                        color: traffic.textColor
                        font.family: traffic.popupFont.family
                        font.pixelSize: 20
                        font.weight: 600
                    }
                }
            }

            Text {
                Layout.topMargin: 4
                visible: traffic.info.connected
                text: qsTr("This session: %1 down, %2 up").arg(traffic.dataSize(traffic.info.sessionDownloaded))
                    .arg(traffic.dataSize(traffic.info.sessionUploaded))
                color: traffic.secondaryColor
                font.family: traffic.popupFont.family
                font.pixelSize: 12
            }

            Text {
                visible: traffic.info.connected && !!traffic.info.ipAddress
                text: traffic.info.ipAddress
                color: traffic.secondaryColor
                font.family: traffic.popupFont.family
                font.pixelSize: 12
            }
        }
    }

    implicitWidth: column.implicitWidth
    implicitHeight: column.implicitHeight + 4

    NetworkTrafficMonitor {
        id: monitor

        interfaceName: traffic.interfaceName
        updateInterval: traffic.updateInterval
    }

    Column {
        id: column

        anchors.centerIn: parent
        spacing: 2

        Repeater {
            model: [
                { arrow: "↓", rate: traffic.info.downloadRate, color: traffic.downloadColor },
                { arrow: "↑", rate: traffic.info.uploadRate, color: traffic.uploadColor }
            ]

            delegate: Column {
                id: entry

                required property var modelData

                anchors.horizontalCenter: parent.horizontalCenter

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: entry.modelData.arrow
                    color: entry.modelData.color
                    font.family: traffic.valueFont.family
                    font.pixelSize: traffic.valueFont.pixelSize
                    font.weight: traffic.valueFont.weight
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: traffic.shortSpeed(entry.modelData.rate)
                    color: traffic.textColor
                    font.family: traffic.valueFont.family
                    font.pixelSize: traffic.valueFont.pixelSize
                    font.weight: traffic.valueFont.weight
                }
            }
        }
    }
}
