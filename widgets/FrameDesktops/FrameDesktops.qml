pragma ComponentBehavior: Bound

import QtQuick
import QtQml.Models
import Yasb
import Yasb.Bar
import Yasb.Themes

// Windows' virtual desktops stacked for a vertical bar: the current one as a pill with its number, the others as
// dots, filled while they hold windows. A click switches to a desktop, the wheel steps through them, and each
// hotkey switches to its desktop: the first to desktop 1, the next to desktop 2, and so on.
Item {
    id: desktops

    required property BarBase bar
    readonly property Theme theme: bar.theme

    property list<string> hotkeys: ["alt+1", "alt+2", "alt+3", "alt+4"]
    // active, cursor or primary: whose bar answers the hotkeys; this bar is on the primary screen only
    property string hotkeyScreen: "primary"

    property int dotSize: 6
    property int pillWidth: 18
    property int pillHeight: 28
    property int spacing: 8
    property color currentColor: theme.colors.accent
    property color currentTextColor: theme.colors.textOnAccent
    property color populatedColor: theme.colors.textSecondary
    property color emptyColor: theme.colors.textDisabled
    property font numberFont
    numberFont.family: theme.bar.font.family
    numberFont.pixelSize: 11
    numberFont.weight: 600
    property int animationDuration: 200

    implicitWidth: Math.max(pillWidth, dotSize)
    implicitHeight: column.implicitHeight + 4

    VirtualDesktops {
        id: service
    }

    WheelHandler {
        onWheel: event => service.step(event.angleDelta.y > 0 ? -1 : 1)
    }

    Instantiator {
        model: desktops.hotkeys

        delegate: Hotkey {
            required property string modelData
            required property int index

            keys: modelData
            screen: desktops.hotkeyScreen
            onActivated: service.switchTo(index + 1)
        }
    }

    Column {
        id: column

        anchors.centerIn: parent
        spacing: desktops.spacing

        Repeater {
            model: service.desktops

            delegate: Item {
                id: desktop

                required property var modelData
                readonly property bool current: modelData.number === service.current

                anchors.horizontalCenter: parent.horizontalCenter
                width: desktops.pillWidth
                height: current ? desktops.pillHeight : desktops.dotSize

                Behavior on height {
                    NumberAnimation { duration: desktops.animationDuration; easing.type: Easing.OutCubic }
                }

                Rectangle {
                    anchors.centerIn: parent
                    width: desktop.current ? desktops.pillWidth : desktops.dotSize
                    height: parent.height
                    radius: width / 2
                    color: desktop.current ? desktops.currentColor
                        : desktop.modelData.populated ? desktops.populatedColor : desktops.emptyColor

                    Behavior on width {
                        NumberAnimation { duration: desktops.animationDuration; easing.type: Easing.OutCubic }
                    }
                    Behavior on color {
                        ColorAnimation { duration: desktops.animationDuration }
                    }
                }

                Text {
                    anchors.centerIn: parent
                    visible: desktop.current
                    text: desktop.modelData.number
                    color: desktops.currentTextColor
                    font.family: desktops.numberFont.family
                    font.pixelSize: desktops.numberFont.pixelSize
                    font.weight: desktops.numberFont.weight
                }

                TapHandler {
                    onTapped: service.switchTo(desktop.modelData.number)
                }

                HoverHandler {
                    cursorShape: Qt.PointingHandCursor
                }
            }
        }
    }
}
