pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Yasb
import Yasb.Bar
import Yasb.Themes
import "../../layouts"

// Caelestia's sidebar: your notifications grouped by app in a tall panel that grows out of a side bar, opened with a
// hotkey or by resting the pointer on the upper end of the bar. Click a notification to open it; the cross dismisses
// it or its app's group. Do not disturb and clear all sit at the bottom.
Item {
    id: sidebar

    required property BarBase bar
    readonly property Theme theme: bar.theme

    property string hotkey: "alt+n"
    // Length of the stretch at the bar's start that opens the sidebar, in pixels
    property int hoverLength: 160
    property int panelWidth: 380
    // Space left above and below the panel along the bar, in pixels
    property int margin: 80
    property color cardColor: theme.colors.card
    property color textColor: theme.colors.text
    property color secondaryColor: theme.colors.textSecondary
    property color tertiaryColor: theme.colors.textTertiary
    property color accentColor: theme.colors.accent
    property color textOnAccentColor: theme.colors.textOnAccent
    property font font
    font.family: theme.popup.font.family
    font.pixelSize: 12
    property font iconFont
    iconFont.family: theme.popup.iconFont.family
    iconFont.pixelSize: 12

    // The notifications by app, newest app first, each app's notifications newest first
    readonly property var groups: {
        const byApp = new Map()
        for (const notification of center.notifications) {
            const key = notification.appId || notification.appName
            if (!byApp.has(key))
                byApp.set(key, { appId: notification.appId, appName: notification.appName || qsTr("Unknown app"),
                    icon: notification.icon, items: [] })
            byApp.get(key).items.push(notification)
        }
        return [...byApp.values()]
    }

    function ago(time: real): string {
        const minutes = Math.floor((Date.now() - time) / 60000)
        if (minutes < 1)
            return qsTr("now")
        if (minutes < 60)
            return qsTr("%1 min").arg(minutes)
        const hours = Math.floor(minutes / 60)
        return hours < 24 ? qsTr("%1 h").arg(hours) : qsTr("%1 d").arg(Math.floor(hours / 24))
    }

    // The bar hides widgets with no size, so the sidebar takes the hover stretch; nothing is drawn there
    implicitWidth: bar.width
    implicitHeight: hoverLength

    Component.onDestruction: drawer.hide()

    HoverHandler {
        id: zoneHover

        onHoveredChanged: {
            if (hovered)
                drawer.open(false)
        }
    }

    Hotkey {
        keys: sidebar.hotkey
        onActivated: drawer.toggle()
    }

    NotificationCenter {
        id: center
    }

    component Label: Text {
        color: sidebar.textColor
        font.family: sidebar.font.family
        font.pixelSize: sidebar.font.pixelSize
        textFormat: Text.PlainText
        elide: Text.ElideRight
    }

    component Dismiss: Text {
        id: dismiss

        signal clicked

        text: ""
        color: dismissHover.hovered ? sidebar.textColor : sidebar.tertiaryColor
        font: sidebar.iconFont
        padding: 4

        HoverHandler {
            id: dismissHover

            cursorShape: Qt.PointingHandCursor
        }

        TapHandler {
            onTapped: dismiss.clicked()
        }
    }

    component Pill: Rectangle {
        id: pill

        required property string label
        property bool on: false

        signal clicked

        implicitWidth: pillText.implicitWidth + 28
        implicitHeight: 32
        radius: 16
        color: on ? sidebar.accentColor : pillHover.hovered ? sidebar.theme.colors.controlHover : sidebar.theme.colors.control

        Label {
            id: pillText

            anchors.centerIn: parent
            text: pill.label
            color: pill.on ? sidebar.textOnAccentColor : sidebar.textColor
        }

        HoverHandler {
            id: pillHover

            cursorShape: Qt.PointingHandCursor
        }

        TapHandler {
            onTapped: pill.clicked()
        }
    }

    FrameDrawer {
        id: drawer

        bar: sidebar.bar
        keepOpen: zoneHover.hovered
        title: "Frame Sidebar"

        ColumnLayout {
            implicitWidth: sidebar.panelWidth
            implicitHeight: sidebar.bar.height - 2 * sidebar.margin
            spacing: 10

            RowLayout {
                Layout.fillWidth: true

                Label {
                    Layout.fillWidth: true
                    text: qsTr("Notifications")
                    font.pixelSize: 16
                    font.weight: 600
                }

                Label {
                    text: center.notifications.length
                    color: sidebar.secondaryColor
                }
            }

            Label {
                Layout.fillWidth: true
                visible: !center.allowed
                text: qsTr("Windows privacy settings block notification access")
                color: sidebar.secondaryColor
                wrapMode: Text.Wrap
            }

            ScrollView {
                Layout.fillWidth: true
                Layout.fillHeight: true
                contentWidth: availableWidth
                clip: true

                ColumnLayout {
                    width: parent.width
                    spacing: 10

                    Label {
                        Layout.alignment: Qt.AlignHCenter
                        Layout.topMargin: 40
                        visible: sidebar.groups.length === 0
                        text: qsTr("All caught up")
                        color: sidebar.tertiaryColor
                        font.pixelSize: 14
                    }

                    Repeater {
                        model: sidebar.groups

                        delegate: Rectangle {
                            id: group

                            required property var modelData

                            Layout.fillWidth: true
                            implicitHeight: groupColumn.implicitHeight + 24
                            radius: 18
                            color: sidebar.cardColor

                            ColumnLayout {
                                id: groupColumn

                                anchors.fill: parent
                                anchors.margins: 12
                                spacing: 8

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 8

                                    Image {
                                        Layout.preferredWidth: 18
                                        Layout.preferredHeight: 18
                                        visible: group.modelData.icon !== ""
                                        source: group.modelData.icon
                                        sourceSize: Qt.size(18, 18)
                                    }

                                    Label {
                                        Layout.fillWidth: true
                                        text: group.modelData.appName
                                        color: sidebar.secondaryColor
                                        font.weight: 600
                                    }

                                    Label {
                                        visible: group.modelData.items.length > 1
                                        text: group.modelData.items.length
                                        color: sidebar.tertiaryColor
                                    }

                                    Dismiss {
                                        onClicked: center.clearApp(group.modelData.appId)
                                    }
                                }

                                Repeater {
                                    model: group.modelData.items

                                    delegate: Rectangle {
                                        id: notification

                                        required property var modelData

                                        Layout.fillWidth: true
                                        implicitHeight: itemRow.implicitHeight + 16
                                        radius: 12
                                        color: itemHover.hovered ? sidebar.theme.colors.hover : "transparent"

                                        RowLayout {
                                            id: itemRow

                                            anchors.fill: parent
                                            anchors.margins: 8
                                            spacing: 10

                                            Image {
                                                Layout.preferredWidth: 36
                                                Layout.preferredHeight: 36
                                                Layout.alignment: Qt.AlignTop
                                                visible: notification.modelData.logo !== ""
                                                source: notification.modelData.logo
                                                sourceSize: Qt.size(72, 72)
                                                fillMode: Image.PreserveAspectCrop
                                            }

                                            ColumnLayout {
                                                Layout.fillWidth: true
                                                spacing: 2

                                                RowLayout {
                                                    Layout.fillWidth: true

                                                    Label {
                                                        Layout.fillWidth: true
                                                        text: notification.modelData.title
                                                        font.weight: 600
                                                    }

                                                    Label {
                                                        text: sidebar.ago(notification.modelData.time)
                                                        color: sidebar.tertiaryColor
                                                        font.pixelSize: 11
                                                    }

                                                    Dismiss {
                                                        onClicked: center.dismiss(notification.modelData.id)
                                                    }
                                                }

                                                Label {
                                                    Layout.fillWidth: true
                                                    visible: text !== ""
                                                    text: notification.modelData.body
                                                    color: sidebar.secondaryColor
                                                    wrapMode: Text.Wrap
                                                    maximumLineCount: 4
                                                }
                                            }
                                        }

                                        HoverHandler {
                                            id: itemHover

                                            cursorShape: Qt.PointingHandCursor
                                        }

                                        TapHandler {
                                            onTapped: {
                                                drawer.close()
                                                center.activate(notification.modelData.id)
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Pill {
                    visible: center.doNotDisturbAvailable
                    label: qsTr("Do not disturb")
                    on: center.doNotDisturb
                    onClicked: center.setDoNotDisturb(!center.doNotDisturb)
                }

                Item {
                    Layout.fillWidth: true
                }

                Pill {
                    visible: center.notifications.length > 0
                    label: qsTr("Clear all")
                    onClicked: center.clearAll()
                }
            }
        }
    }
}
