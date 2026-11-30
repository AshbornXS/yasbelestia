pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import Yasb
import Yasb.Bar
import Yasb.Themes

// CPU usage as a ring with the percentage inside, for a vertical bar. Its usage, cores, frequency and the last
// minute's graph show in the bar's shared panel.
Item {
    id: cpu

    required property BarBase bar
    readonly property Theme theme: bar.theme

    property int updateInterval: 2000
    property int ringSize: 28
    property real ringWidth: 2.5
    property color textColor: theme.colors.text
    property color secondaryColor: theme.colors.textSecondary
    property color trackColor: theme.colors.divider
    property color ringColor: theme.colors.accent
    property color highColor: theme.colors.critical
    // At or above this percentage the ring takes highColor
    property int highThreshold: 85
    property font valueFont
    valueFont.family: theme.bar.font.family
    valueFont.pixelSize: 10
    valueFont.weight: 600
    property font popupFont
    popupFont.family: theme.popup.font.family
    popupFont.pixelSize: 12

    property list<real> history: []
    readonly property real percent: monitor.data.percent.total
    readonly property color levelColor: percent >= highThreshold ? highColor : ringColor

    property Component popout: Component {
        ColumnLayout {
            spacing: 6

            Text {
                text: qsTr("CPU")
                color: cpu.secondaryColor
                font.family: cpu.popupFont.family
                font.pixelSize: 12
            }

            Text {
                text: `${Math.round(cpu.percent)}%`
                color: cpu.textColor
                font.family: cpu.popupFont.family
                font.pixelSize: 28
                font.weight: 600
            }

            // The last minute, newest on the right
            Shape {
                Layout.preferredWidth: 240
                Layout.preferredHeight: 48
                preferredRendererType: Shape.CurveRenderer

                ShapePath {
                    strokeColor: cpu.levelColor
                    strokeWidth: 1.5
                    fillColor: "transparent"

                    PathPolyline {
                        path: cpu.history.map((value, index) => Qt.point(index * 240 / 59, 48 - value / 100 * 46 - 1))
                    }
                }
            }

            Text {
                Layout.topMargin: 4
                text: qsTr("%1 cores, %2 threads").arg(cpu.monitorData.cores.physical).arg(cpu.monitorData.cores.total)
                color: cpu.secondaryColor
                font.family: cpu.popupFont.family
                font.pixelSize: 12
            }

            Text {
                text: qsTr("%1 GHz, up to %2 GHz").arg((cpu.monitorData.freq.current / 1000).toFixed(2))
                    .arg((cpu.monitorData.freq.max / 1000).toFixed(2))
                color: cpu.secondaryColor
                font.family: cpu.popupFont.family
                font.pixelSize: 12
            }
        }
    }

    readonly property var monitorData: monitor.data

    implicitWidth: ringSize
    implicitHeight: ringSize + 4

    CpuMonitor {
        id: monitor

        updateInterval: cpu.updateInterval
        onDataChanged: cpu.history = [...cpu.history, monitor.data.percent.total].slice(-60)
    }

    Shape {
        anchors.centerIn: parent
        width: cpu.ringSize
        height: cpu.ringSize
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            strokeColor: cpu.trackColor
            strokeWidth: cpu.ringWidth
            fillColor: "transparent"

            PathAngleArc {
                centerX: cpu.ringSize / 2
                centerY: cpu.ringSize / 2
                radiusX: (cpu.ringSize - cpu.ringWidth) / 2
                radiusY: radiusX
                startAngle: 0
                sweepAngle: 360
            }
        }

        ShapePath {
            strokeColor: cpu.levelColor
            strokeWidth: cpu.ringWidth
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap

            PathAngleArc {
                centerX: cpu.ringSize / 2
                centerY: cpu.ringSize / 2
                radiusX: (cpu.ringSize - cpu.ringWidth) / 2
                radiusY: radiusX
                startAngle: -90
                sweepAngle: 360 * Math.min(1, cpu.percent / 100)
            }
        }
    }

    Text {
        anchors.centerIn: parent
        text: Math.round(cpu.percent)
        color: cpu.textColor
        font.family: cpu.valueFont.family
        font.pixelSize: cpu.valueFont.pixelSize
        font.weight: cpu.valueFont.weight
    }
}
