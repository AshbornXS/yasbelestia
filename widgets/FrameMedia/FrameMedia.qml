pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Yasb
import Yasb.Bar
import Yasb.Themes
import "../FrameWelcome"

Item {
    id: root

    required property BarBase bar
    readonly property Theme theme: bar.theme

    component Settings: QtObject {
        required property Theme theme

        property int padding: 4
        property int itemSize: 30
        property color pillColor: theme.colors.card
        property color buttonColor: theme.colors.hover
        property color textColor: theme.colors.text
        property color secondaryColor: theme.colors.textSecondary
        property color accentColor: theme.colors.accent
        property int iconSize: theme.bar.iconFont.pixelSize
    }

    readonly property Settings settings: Settings { theme: root.theme }
    readonly property font barIconFont: theme.bar.iconFont
    readonly property int padding: settings.padding
    readonly property int itemSize: settings.itemSize
    readonly property color pillColor: settings.pillColor
    readonly property color buttonColor: settings.buttonColor
    readonly property color textColor: settings.textColor
    readonly property color secondaryColor: settings.secondaryColor
    readonly property color accentColor: settings.accentColor

    readonly property bool isVertical: Boolean(bar.vertical)
    property bool popoutOpen: false
    property int sessionSwitchDir: 0
    readonly property real devicePixelRatio: Window.window ? Window.window.devicePixelRatio : 1

    implicitWidth: visible ? pill.implicitWidth : 0
    implicitHeight: visible ? pill.implicitHeight : 0
    visible: ThemeSettings.mediaWidget && player.available && player.title !== ""

    NowPlaying {
        id: player
        // Poll every second only while visible, playing, and time is shown (horizontal bar or open popout)
        positionInterval: root.visible && player.playing && (!root.isVertical || root.popoutOpen) ? 1000 : 30000
    }

    AudioOutput {
        id: audio
    }

    readonly property var activeAppAudio: {
        try {
            const list = audio.apps
            if (!list || list.length === 0) return null
            const proc = String(player.process || "").toLowerCase()
            const procBase = proc.replace(/\.exe$/i, "")
            const appN = String(player.appName || "").toLowerCase()
            const appI = String(player.appId || "").toLowerCase()
            if (proc === "" && appN === "" && appI === "") return null
            for (let i = 0; i < list.length; i++) {
                const item = list[i]
                if (!item) continue
                const itemProc = String(item.process || "").toLowerCase()
                const itemProcBase = itemProc.replace(/\.exe$/i, "")
                const itemName = String(item.name || "").toLowerCase()
                const itemAppId = String(item.appId || "").toLowerCase()
                if ((proc !== "" && itemProc === proc) ||
                    (procBase !== "" && (itemProcBase === procBase || itemName.includes(procBase))) ||
                    (appI !== "" && itemAppId !== "" && itemAppId === appI) ||
                    (appN !== "" && itemName !== "" && (itemName.includes(appN) || appN.includes(itemName)))) {
                    return item
                }
            }
        } catch (e) {
            return null
        }
        return null
    }

    function openPlayerApp() {
        player.openApp()
    }

    function formatTime(sec: real): string {
        if (isNaN(sec) || sec <= 0) return "00:00"
        const total = Math.floor(sec)
        const h = Math.floor(total / 3600)
        const m = Math.floor((total % 3600) / 60)
        const s = total % 60
        const mm = (m < 10 ? "0" : "") + m
        const ss = (s < 10 ? "0" : "") + s
        return h > 0 ? (h + ":" + mm + ":" + ss) : (mm + ":" + ss)
    }

    function sourceDisplayName(): string {
        if (player.appName && player.appName !== "") return player.appName
        const raw = (player.process || player.appId || "Media").replace(/\.exe$/i, "")
        return raw.charAt(0).toUpperCase() + raw.slice(1)
    }

    component BarMarqueeText: Item {
        id: mq
        property string text: ""
        property font font
        property color color: root.textColor
        property bool active: true

        readonly property real overflow: Math.max(0, measureText.implicitWidth - width)
        readonly property bool shouldScroll: active && overflow > 2

        implicitHeight: measureText.implicitHeight
        clip: true

        onTextChanged: {
            scrollAnim.stop()
            scrollRow.x = 0
            if (shouldScroll) scrollAnim.restart()
        }

        onShouldScrollChanged: {
            if (shouldScroll) scrollAnim.restart()
            else {
                scrollAnim.stop()
                scrollRow.x = 0
            }
        }

        Text {
            id: measureText
            visible: false
            text: mq.text
            font: mq.font
        }

        Row {
            id: scrollRow
            spacing: 28
            x: 0

            Text {
                text: mq.text
                font: mq.font
                color: mq.color
            }

            Text {
                visible: mq.shouldScroll
                text: mq.text
                font: mq.font
                color: mq.color
            }
        }

        SequentialAnimation {
            id: scrollAnim
            loops: Animation.Infinite
            running: false

            PauseAnimation { duration: 1200 }
            NumberAnimation {
                target: scrollRow
                property: "x"
                from: 0
                to: -(measureText.implicitWidth + 28)
                duration: Math.max(2200, Math.round((measureText.implicitWidth + 28) * 28))
                easing.type: Easing.Linear
            }
            ScriptAction { script: scrollRow.x = 0 }
        }
    }

    component BarCoverDisc: Item {
        id: disc
        property int discSize: 30

        readonly property real dpr: root.devicePixelRatio
        readonly property bool hasCover: player.thumbnail !== "" && coverImg.status === Image.Ready

        implicitWidth: discSize
        implicitHeight: discSize

        Rectangle {
            id: circleMask
            anchors.fill: parent
            radius: width / 2
            visible: false
            layer.enabled: true
        }

        Image {
            id: coverImg
            anchors.fill: parent
            visible: disc.hasCover
            asynchronous: true
            source: player.thumbnail
            sourceSize: Qt.size(
                Math.max(1, Math.ceil(disc.discSize * disc.dpr)),
                Math.max(1, Math.ceil(disc.discSize * disc.dpr))
            )
            fillMode: Image.PreserveAspectCrop
            smooth: true
            layer.enabled: visible
            layer.smooth: true
            layer.effect: MultiEffect {
                maskEnabled: true
                maskSource: circleMask
                maskThresholdMin: 0.5
                maskSpreadAtMin: 1
            }
        }

        Rectangle {
            anchors.fill: parent
            radius: width / 2
            visible: !disc.hasCover
            color: root.buttonColor

            Text {
                anchors.centerIn: parent
                text: "music_note"
                font.family: root.barIconFont.family
                font.pixelSize: disc.discSize * 0.5
                color: root.textColor
            }
        }
    }

    component BarControlBtn: Rectangle {
        id: btn
        required property string glyph
        property int btnSize: root.itemSize
        property int iconSize: 16
        property bool actionEnabled: true
        signal clicked

        width: btnSize
        height: btnSize
        radius: height / 2
        scale: actionEnabled ? (hoverHandler.hovered ? 1.05 : 1.0) : 0.92
        opacity: actionEnabled ? 1.0 : 0.36

        Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
        Behavior on opacity { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
        Behavior on color { ColorAnimation { duration: 160 } }

        color: {
            if (!actionEnabled) return root.buttonColor
            return hoverHandler.hovered ? Qt.alpha(root.accentColor, 0.22) : root.buttonColor
        }

        Text {
            anchors.centerIn: parent
            text: btn.glyph
                    font.family: root.barIconFont.family
            font.pixelSize: btn.iconSize
            color: (btn.actionEnabled && hoverHandler.hovered) ? root.accentColor : root.textColor
            Behavior on color { ColorAnimation { duration: 160 } }
        }

        HoverHandler {
            id: hoverHandler
            enabled: btn.actionEnabled
            cursorShape: btn.actionEnabled ? Qt.PointingHandCursor : Qt.ArrowCursor
        }

        TapHandler {
            enabled: btn.actionEnabled
            gesturePolicy: TapHandler.ReleaseWithinBounds
            onTapped: btn.clicked()
        }
    }

    // Horizontal bar layout component
    Component {
        id: horizontalBarComponent

        RowLayout {
            spacing: 8

            Item {
                implicitWidth: leftRow.implicitWidth
                implicitHeight: root.itemSize

                RowLayout {
                    id: leftRow
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 8

                    BarCoverDisc {
                        discSize: root.itemSize
                        opacity: player.playing ? 1.0 : 0.55
                        Behavior on opacity { NumberAnimation { duration: 200 } }
                    }

                    ColumnLayout {
                        spacing: 0
                        Layout.minimumWidth: 135
                        Layout.preferredWidth: 135
                        Layout.maximumWidth: 135

                        BarMarqueeText {
                            Layout.fillWidth: true
                            text: player.title || qsTr("No Media")
                            font.family: root.theme.popup.font.family
                            font.pixelSize: 11
                            font.bold: true
                            color: leftHover.hovered ? root.accentColor : root.textColor
                            active: leftHover.hovered
                        }

                        Text {
                            text: root.formatTime(player.position) + " / " + root.formatTime(player.duration)
                            font.family: root.theme.popup.font.family
                            font.pixelSize: 10
                            font.features: ({ "tnum": 1 })
                            color: root.secondaryColor
                        }
                    }
                }

                HoverHandler {
                    id: leftHover
                    cursorShape: Qt.PointingHandCursor
                }

                TapHandler {
                    gesturePolicy: TapHandler.ReleaseWithinBounds
                    onTapped: root.openPlayerApp()
                }
            }

            RowLayout {
                spacing: 4

                BarControlBtn {
                    glyph: "skip_previous"
                    actionEnabled: player.canPrevious
                    onClicked: player.previous()
                }

                BarControlBtn {
                    glyph: player.playing ? "pause" : "play_arrow"
                    actionEnabled: player.canPlayPause
                    onClicked: player.playPause()
                }

                BarControlBtn {
                    glyph: "skip_next"
                    actionEnabled: player.canNext
                    onClicked: player.next()
                }
            }
        }
    }

    // Vertical bar layout component
    Component {
        id: verticalBarComponent

        Item {
            implicitWidth: root.itemSize
            implicitHeight: root.itemSize

            BarCoverDisc {
                anchors.centerIn: parent
                discSize: root.itemSize
                opacity: vertHover.hovered ? 0.35 : (player.playing ? 1.0 : 0.55)
                Behavior on opacity { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
            }

            Rectangle {
                anchors.fill: parent
                radius: width / 2
                color: Qt.alpha(root.pillColor, 0.45)
                opacity: vertHover.hovered ? 1.0 : 0.0
                Behavior on opacity { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }

                Text {
                    anchors.centerIn: parent
                text: player.playing ? "pause" : "play_arrow"
                    font.family: root.barIconFont.family
                    font.pixelSize: 18
                    color: root.textColor
                }
            }

            HoverHandler {
                id: vertHover
                enabled: player.canPlayPause
                cursorShape: player.canPlayPause ? Qt.PointingHandCursor : Qt.ArrowCursor
            }

            TapHandler {
                enabled: player.canPlayPause
                gesturePolicy: TapHandler.ReleaseWithinBounds
                onTapped: player.playPause()
            }
        }
    }

    // Main pill container on the bar with wheel seek/track & middle-click session switch
    Rectangle {
        id: pill
        anchors.centerIn: parent
        implicitWidth: (barLayoutLoader.item ? (barLayoutLoader.item as Item).implicitWidth : root.itemSize) + 2 * root.padding
        implicitHeight: (barLayoutLoader.item ? (barLayoutLoader.item as Item).implicitHeight : root.itemSize) + 2 * root.padding
        radius: Math.min(implicitWidth, implicitHeight) / 2
        color: root.pillColor

        WheelHandler {
            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
            onWheel: function(event) {
                const forward = event.angleDelta.y > 0
                if (event.modifiers & Qt.ShiftModifier) {
                    if (forward && player.canNext) player.next()
                    else if (!forward && player.canPrevious) player.previous()
                } else if (player.canSeek && player.duration > 0) {
                    const delta = forward ? 5 : -5
                    const target = Math.max(0, Math.min(player.duration, player.position + delta))
                    player.seek(target)
                }
            }
        }

        TapHandler {
            acceptedButtons: Qt.MiddleButton
            onTapped: {
                if (player.sessionCount > 1) {
                    player.switchSession(1)
                }
            }
        }

        Loader {
            id: barLayoutLoader
            anchors.centerIn: parent
            sourceComponent: root.isVertical ? verticalBarComponent : horizontalBarComponent
        }
    }

    // Extracted standalone popout component
    property Component popout: Component {
        FrameMediaPopout {
            host: root
            mediaPlayer: player
            output: audio
            widgetTheme: root.theme
        }
    }
}
