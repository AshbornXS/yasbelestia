pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Yasb
import Yasb.Themes

Item {
    id: popoutRoot

    required property var host
    required property NowPlaying mediaPlayer
    required property AudioOutput output
    required property Theme widgetTheme

    readonly property color textColor: host.textColor
    readonly property color secondaryColor: host.secondaryColor
    readonly property color accentColor: host.accentColor
    readonly property color pillColor: host.pillColor
    readonly property color buttonColor: host.buttonColor
    readonly property var activeAppAudio: host.activeAppAudio
    property int sessionSwitchDir: 0
    readonly property real dprValue: host.devicePixelRatio

    function formatTime(seconds: real): string { return host.formatTime(seconds) }
    function sourceDisplayName(): string { return host.sourceDisplayName() }
    function openPlayerApp() { host.openPlayerApp() }

    implicitWidth: 445
    implicitHeight: Math.max(186, popoutRow.implicitHeight + 16)
    clip: true

    Component.onCompleted: {
        host.popoutOpen = true
        rightInfoCol.lastAnimatedTitle = mediaPlayer.title
        output.refreshApps()
    }

    Timer {
        id: appAudioRefreshTimer
        interval: 3000
        repeat: true
        running: popoutRoot.visible && Boolean(popoutRoot.host && popoutRoot.host.visible) && !volDragArea.pressed
        onTriggered: if (popoutRoot.output) popoutRoot.output.refreshApps()
    }

    Component.onDestruction: {
        host.popoutOpen = false
    }

    component MarqueeText: Item {
        id: mq
        property string text: ""
        property font font
        property color color: popoutRoot.textColor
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

    component SpinningVinylDisc: Item {
        id: disc
        property int discSize: 118

        readonly property real dpr: popoutRoot.dprValue
        readonly property bool hasCover: popoutRoot.mediaPlayer.thumbnail !== "" && coverImg.status === Image.Ready

        implicitWidth: discSize
        implicitHeight: discSize

        Rectangle {
            anchors.centerIn: parent
            width: disc.discSize + 4
            height: disc.discSize + 4
            radius: width / 2
            color: "transparent"
            border.width: 1
            border.color: Qt.alpha(popoutRoot.accentColor, 0.5)
        }

        Item {
            id: rotatingContainer
            width: disc.discSize
            height: disc.discSize
            anchors.centerIn: parent

            Loader {
                active: popoutRoot.visible
                sourceComponent: RotationAnimator {
                    target: rotatingContainer
                    from: 0
                    to: 360
                    duration: 14000
                    loops: Animation.Infinite
                    running: popoutRoot.visible && popoutRoot.host.visible
                    paused: running && !popoutRoot.mediaPlayer.playing
                }
            }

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
                source: popoutRoot.mediaPlayer.thumbnail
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
                color: popoutRoot.buttonColor

                Text {
                    anchors.centerIn: parent
        text: "music_note"
                    font.family: popoutRoot.widgetTheme.bar.iconFont.family
                    font.pixelSize: disc.discSize * 0.5
                    color: popoutRoot.textColor
                }
            }

            // Subtle inner vinyl label ring
            Rectangle {
                width: Math.max(22, disc.discSize * 0.28)
                height: width
                radius: width / 2
                anchors.centerIn: parent
                color: "transparent"
                border.width: 1
                border.color: Qt.alpha(popoutRoot.textColor, 0.2)
            }

            // Center spindle hole
            Rectangle {
                width: Math.max(8, disc.discSize * 0.11)
                height: width
                radius: width / 2
                anchors.centerIn: parent
                color: popoutRoot.pillColor
                border.width: 1
                border.color: Qt.alpha(popoutRoot.textColor, 0.25)
            }
        }
    }

    component PopoutControlBtn: Rectangle {
        id: btn
        required property string glyph
        property int btnSize: 32
        property int iconSize: 18
        property bool highlighted: false
        property bool transparentBg: false
        property bool activeState: false
        property bool actionEnabled: true
        signal clicked

        width: btnSize
        height: btnSize
        radius: highlighted ? (popoutRoot.mediaPlayer.playing ? 12 : height / 2) : height / 2
        scale: actionEnabled ? (hoverHandler.hovered ? 1.05 : 1.0) : 0.92
        opacity: actionEnabled ? 1.0 : 0.36

        Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
        Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
        Behavior on opacity { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
        Behavior on color { ColorAnimation { duration: 160 } }

        color: {
            if (!actionEnabled) {
                if (highlighted) return popoutRoot.accentColor
                if (activeState) return Qt.alpha(popoutRoot.accentColor, 0.18)
                return transparentBg ? "transparent" : popoutRoot.buttonColor
            }
            if (highlighted) return hoverHandler.hovered ? Qt.lighter(popoutRoot.accentColor, 1.15) : popoutRoot.accentColor
            if (activeState) return hoverHandler.hovered ? Qt.alpha(popoutRoot.accentColor, 0.28) : Qt.alpha(popoutRoot.accentColor, 0.18)
            if (transparentBg) return hoverHandler.hovered ? Qt.alpha(popoutRoot.textColor, 0.1) : "transparent"
            return hoverHandler.hovered ? Qt.alpha(popoutRoot.accentColor, 0.22) : popoutRoot.buttonColor
        }

        Text {
            anchors.centerIn: parent
            text: btn.glyph
            font.family: popoutRoot.widgetTheme.bar.iconFont.family
            font.pixelSize: btn.iconSize
            color: {
                if (btn.highlighted) return popoutRoot.pillColor
                if (btn.activeState || (btn.actionEnabled && hoverHandler.hovered)) return popoutRoot.accentColor
                return popoutRoot.textColor
            }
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

    RowLayout {
        id: popoutRow
        anchors.fill: parent
        anchors.margins: 8
        spacing: 18

        // Left: spinning vinyl disc surrounded by a single-Canvas radial visualizer
        Item {
            id: visualizerContainer
            readonly property int discDiameter: 118
            Layout.preferredWidth: 164
            Layout.preferredHeight: 164
            Layout.alignment: Qt.AlignVCenter
            opacity: rightInfoCol.trackFade * rightInfoCol.sessionFade
            scale: rightInfoCol.sessionScale
            transform: Translate { x: rightInfoCol.trackSlideX; y: rightInfoCol.sessionSlideY }

            AudioLevels {
                id: visualizer
                bands: 44
                running: popoutRoot.visible && popoutRoot.host.visible
                onLevelsChanged: radialCanvas.requestPaint()
                onPlayingChanged: radialCanvas.requestPaint()
            }

            Canvas {
                id: radialCanvas
                anchors.fill: parent

                onVisibleChanged: {
                    if (visible) radialCanvas.requestPaint()
                }

                Connections {
                    target: popoutRoot.host
                    function onAccentColorChanged() { radialCanvas.requestPaint() }
                }

                Connections {
                    target: popoutRoot.mediaPlayer
                    function onPlayingChanged() { radialCanvas.requestPaint() }
                    function onTitleChanged() { radialCanvas.requestPaint() }
                    function onAppIdChanged() { radialCanvas.requestPaint(); popoutRoot.output.refreshApps() }
                }

                onPaint: {
                    const ctx = getContext("2d")
                    ctx.reset()
                    const cx = width / 2
                    const cy = height / 2
                    const innerR = visualizerContainer.discDiameter / 2 + 5
                    const count = visualizer.bands
                    const step = (Math.PI * 2) / count
                    const isAudible = popoutRoot.mediaPlayer.playing

                    ctx.lineWidth = 2.5
                    ctx.lineCap = "round"

                    for (let i = 0; i < count; i++) {
                        const level = isAudible ? (visualizer.levels[i] ?? 0) : 0
                        const barLen = 2.5 + level * 15
                        const angle = i * step - Math.PI / 2
                        const cosA = Math.cos(angle)
                        const sinA = Math.sin(angle)

                        ctx.strokeStyle = Qt.alpha(popoutRoot.accentColor, isAudible ? (0.35 + 0.65 * level) : 0.28)
                        ctx.beginPath()
                        ctx.moveTo(cx + cosA * innerR, cy + sinA * innerR)
                        ctx.lineTo(cx + cosA * (innerR + barLen), cy + sinA * (innerR + barLen))
                        ctx.stroke()
                    }
                }
            }

            SpinningVinylDisc {
                anchors.centerIn: parent
                discSize: visualizerContainer.discDiameter
                opacity: rightInfoCol.pendingAction ? 0.45 : (popoutRoot.mediaPlayer.playing ? 1.0 : 0.72)
                Behavior on opacity { NumberAnimation { duration: 160 } }
            }

            // Loading spinner overlay while waiting for remote player (e.g. Spotify Connect)
            Item {
                id: discSpinner
                anchors.centerIn: parent
                width: 34
                height: 34
                visible: opacity > 0.01
                opacity: rightInfoCol.pendingAction ? 1.0 : 0.0
                Behavior on opacity { NumberAnimation { duration: 140 } }

                Rectangle {
                    anchors.fill: parent
                    radius: width / 2
                    color: Qt.alpha(popoutRoot.pillColor, 0.85)
                    border.width: 2
                    border.color: Qt.alpha(popoutRoot.textColor, 0.15)
                }

                Canvas {
                    id: spinnerArc
                    anchors.fill: parent
                    onPaint: {
                        const ctx = getContext("2d")
                        ctx.reset()
                        ctx.strokeStyle = popoutRoot.accentColor
                        ctx.lineWidth = 2.5
                        ctx.lineCap = "round"
                        ctx.beginPath()
                        ctx.arc(width / 2, height / 2, width / 2 - 2, -Math.PI / 2, Math.PI * 0.65)
                        ctx.stroke()
                    }
                    Connections {
                        target: popoutRoot.host
                        function onAccentColorChanged() { spinnerArc.requestPaint() }
                    }
                }

                RotationAnimator on rotation {
                    from: 0
                    to: 360
                    duration: 750
                    loops: Animation.Infinite
                    running: discSpinner.visible
                }
            }
        }

        // Right column: source badge, session switcher, track info, progress, app volume, controls
        ColumnLayout {
            id: rightInfoCol
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 7

            property real sessionSlideY: 0
            property real sessionFade: 1.0
            property real sessionScale: 1.0
            property real trackSlideX: 0
            property real trackFade: 1.0
            property int pendingTrackDir: 1
            property int activeTrackDir: 1
            property string lastAnimatedTitle: ""
            property bool pendingAction: false

            Timer {
                id: pendingTimeout
                interval: 2500
                onTriggered: rightInfoCol.pendingAction = false
            }

            function requestTrackSwitch(dir: int) {
                pendingTrackDir = dir
                pendingAction = true
                pendingTimeout.restart()
                if (dir > 0) popoutRoot.mediaPlayer.next()
                else popoutRoot.mediaPlayer.previous()
            }

            function requestPlayPause() {
                pendingAction = true
                pendingTimeout.restart()
                popoutRoot.mediaPlayer.playPause()
            }

            Connections {
                target: popoutRoot.mediaPlayer
                function onPlayingChanged() {
                    rightInfoCol.pendingAction = false
                    pendingTimeout.stop()
                }
                function onTitleChanged() {
                    rightInfoCol.pendingAction = false
                    pendingTimeout.stop()
                    if (!popoutRoot.visible || sessionSlideAnim.running) return
                    if (popoutRoot.mediaPlayer.title === "" || popoutRoot.mediaPlayer.title === rightInfoCol.lastAnimatedTitle) return
                    rightInfoCol.lastAnimatedTitle = popoutRoot.mediaPlayer.title
                    rightInfoCol.activeTrackDir = rightInfoCol.pendingTrackDir
                    rightInfoCol.pendingTrackDir = 1
                    trackSlideAnim.restart()
                }
            }

            SequentialAnimation {
                id: trackSlideAnim
                ScriptAction {
                    script: {
                        rightInfoCol.trackSlideX = rightInfoCol.activeTrackDir * 24
                        rightInfoCol.trackFade = 0.0
                    }
                }
                ParallelAnimation {
                    NumberAnimation {
                        target: rightInfoCol
                        property: "trackSlideX"
                        to: 0
                        duration: 220
                        easing.type: Easing.OutQuint
                    }
                    NumberAnimation {
                        target: rightInfoCol
                        property: "trackFade"
                        to: 1.0
                        duration: 200
                        easing.type: Easing.OutCubic
                    }
                }
            }

            function triggerSessionSwitch(dir: int) {
                popoutRoot.sessionSwitchDir = dir
                popoutRoot.mediaPlayer.switchSession(dir)
                sessionSlideAnim.restart()
            }

            SequentialAnimation {
                id: sessionSlideAnim
                ScriptAction {
                    script: {
                        rightInfoCol.sessionSlideY = -popoutRoot.sessionSwitchDir * 14
                        rightInfoCol.sessionFade = 0.25
                        rightInfoCol.sessionScale = 0.98
                    }
                }
                ParallelAnimation {
                    NumberAnimation {
                        target: rightInfoCol
                        property: "sessionSlideY"
                        to: 0
                        duration: 180
                        easing.type: Easing.OutQuint
                    }
                    NumberAnimation {
                        target: rightInfoCol
                        property: "sessionFade"
                        to: 1.0
                        duration: 160
                        easing.type: Easing.OutCubic
                    }
                    NumberAnimation {
                        target: rightInfoCol
                        property: "sessionScale"
                        to: 1.0
                        duration: 180
                        easing.type: Easing.OutQuint
                    }
                }
                ScriptAction {
                    script: {
                        popoutRoot.sessionSwitchDir = 0
                    }
                }
            }

            // Top row: source badge + compact session switcher chip
            RowLayout {
                Layout.fillWidth: true
                spacing: 6

                Rectangle {
                    opacity: rightInfoCol.sessionFade
                    transform: Translate { y: rightInfoCol.sessionSlideY }
                    height: 24
                    implicitWidth: Math.min(160, sourceBadgeRow.implicitWidth + 16)
                    radius: 12
                    color: Qt.alpha(popoutRoot.textColor, 0.08)

                    RowLayout {
                        id: sourceBadgeRow
                        anchors.centerIn: parent
                        spacing: 6

                        Text {
                            text: "music_note"
                            font.family: popoutRoot.widgetTheme.bar.iconFont.family
                            font.pixelSize: 13
                            color: popoutRoot.accentColor
                        }

                        Text {
                            text: popoutRoot.sourceDisplayName()
                            font.family: popoutRoot.widgetTheme.popup.font.family
                            font.pixelSize: 11
                            font.bold: true
                            Layout.maximumWidth: 120
                            elide: Text.ElideRight
                            color: popoutRoot.textColor
                        }
                    }
                }

                Item { Layout.fillWidth: true }

                // Compact circular session switcher chip (visible when 2+ media players are open)
                Rectangle {
                    visible: popoutRoot.mediaPlayer.sessionCount > 1
                    width: 24
                    height: 24
                    radius: 12
                    color: switchChipArea.containsMouse
                           ? Qt.alpha(popoutRoot.accentColor, 0.22)
                           : Qt.alpha(popoutRoot.textColor, 0.08)

                    Behavior on color { ColorAnimation { duration: 140 } }

                    Text {
                        anchors.centerIn: parent
                        text: "swap_vert"
                        font.family: popoutRoot.widgetTheme.bar.iconFont.family
                        font.pixelSize: 15
                        color: switchChipArea.containsMouse ? popoutRoot.accentColor : popoutRoot.textColor
                    }

                    MouseArea {
                        id: switchChipArea
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        cursorShape: Qt.PointingHandCursor
                        onClicked: function(mouse) {
                            rightInfoCol.triggerSessionSwitch(mouse.button === Qt.RightButton ? -1 : 1)
                        }
                    }

                                        WheelHandler {
                        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                        onWheel: function(event) {
                            rightInfoCol.triggerSessionSwitch(event.angleDelta.y > 0 ? -1 : 1)
                        }
                    }
                }

                // Compact per-app volume icon chip (expands vertical slider on hover)
                Item {
                    id: appVolChip
                    visible: popoutRoot.activeAppAudio !== null
                    width: 24
                    height: 24
                    z: 20

                    property int localVol: popoutRoot.activeAppAudio ? popoutRoot.activeAppAudio.volume : 100
                    property bool localMuted: popoutRoot.activeAppAudio ? popoutRoot.activeAppAudio.muted : false
                    property bool expanded: false

                    readonly property bool pointerInside: volIconArea.containsMouse || volPopupHover.hovered || volDragArea.pressed

                    onPointerInsideChanged: {
                        if (pointerInside) {
                            collapseTimer.stop()
                            expanded = true
                        } else {
                            collapseTimer.restart()
                        }
                    }

                    Timer {
                        id: collapseTimer
                        interval: 250
                        onTriggered: if (!appVolChip.pointerInside) appVolChip.expanded = false
                    }

                    Connections {
                        target: popoutRoot.host
                        function onActiveAppAudioChanged() {
                            if (popoutRoot.activeAppAudio) {
                                appVolChip.localVol = popoutRoot.activeAppAudio.volume
                                appVolChip.localMuted = popoutRoot.activeAppAudio.muted
                            }
                        }
                    }

                    // Top speaker button
                    Rectangle {
                        anchors.fill: parent
                        radius: 12
                        color: (volIconArea.containsMouse || appVolChip.expanded)
                               ? Qt.alpha(popoutRoot.accentColor, 0.22)
                               : Qt.alpha(popoutRoot.textColor, 0.08)

                        Behavior on color { ColorAnimation { duration: 140 } }

                        Text {
                            anchors.centerIn: parent
                            text: appVolChip.localMuted || appVolChip.localVol === 0
                                  ? "volume_off"
                                  : (appVolChip.localVol < 50 ? "volume_down" : "volume_up")
                            font.family: popoutRoot.widgetTheme.bar.iconFont.family
                            font.pixelSize: 15
                            color: appVolChip.localMuted
                                   ? popoutRoot.secondaryColor
                                   : ((volIconArea.containsMouse || appVolChip.expanded) ? popoutRoot.accentColor : popoutRoot.textColor)
                        }

                        MouseArea {
                            id: volIconArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (!popoutRoot.activeAppAudio) return
                                appVolChip.localMuted = !appVolChip.localMuted
                                popoutRoot.output.setAppMuted(popoutRoot.activeAppAudio.key, appVolChip.localMuted)
                            }
                        }

                        WheelHandler {
                            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                            onWheel: function(event) {
                                if (!popoutRoot.activeAppAudio) return
                                const delta = event.angleDelta.y > 0 ? 5 : -5
                                const pct = Math.max(0, Math.min(100, appVolChip.localVol + delta))
                                appVolChip.localVol = pct
                                popoutRoot.output.setAppVolume(popoutRoot.activeAppAudio.key, pct)
                            }
                        }
                    }

                    // Hover-expanded vertical slider capsule directly below the speaker icon
                    Rectangle {
                        id: volDropdown
                        anchors.top: parent.bottom
                        anchors.topMargin: 4
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: 28
                        height: appVolChip.expanded ? 112 : 0
                        opacity: appVolChip.expanded ? 1.0 : 0.0
                        visible: height > 1
                        clip: true
                        radius: 14
                        color: Qt.darker(popoutRoot.pillColor, 1.15)
                        border.width: 1
                        border.color: Qt.alpha(popoutRoot.textColor, 0.16)

                        Behavior on height { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
                        Behavior on opacity { NumberAnimation { duration: 130 } }

                        HoverHandler {
                            id: volPopupHover
                        }

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.topMargin: 6
                            anchors.bottomMargin: 8
                            spacing: 4

                            Text {
                                Layout.alignment: Qt.AlignHCenter
                                text: appVolChip.localVol + "%"
                                font.family: popoutRoot.widgetTheme.popup.font.family
                                font.pixelSize: 8
                                font.bold: true
                                font.features: ({ "tnum": 1 })
                                color: popoutRoot.secondaryColor
                            }

                            Item {
                                id: volTrack
                                Layout.alignment: Qt.AlignHCenter
                                Layout.fillHeight: true
                                width: 18

                                readonly property real volRatio: Math.max(0, Math.min(1, appVolChip.localVol / 100))

                                Rectangle {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    width: 3
                                    height: parent.height
                                    radius: 1.5
                                    color: Qt.alpha(popoutRoot.textColor, 0.18)
                                }

                                Rectangle {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    anchors.bottom: parent.bottom
                                    width: 3
                                    height: parent.height * volTrack.volRatio
                                    radius: 1.5
                                    color: appVolChip.localMuted ? popoutRoot.secondaryColor : popoutRoot.accentColor
                                }

                                Rectangle {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    y: Math.max(0, Math.min(parent.height - height, parent.height * (1 - volTrack.volRatio) - height / 2))
                                    width: volDragArea.pressed ? 10 : 8
                                    height: width
                                    radius: width / 2
                                    color: appVolChip.localMuted ? popoutRoot.secondaryColor : popoutRoot.accentColor
                                }

                                MouseArea {
                                    id: volDragArea
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor

                                    function updateVolFromY(my: real) {
                                        if (!popoutRoot.activeAppAudio) return
                                        const ratio = 1 - Math.max(0, Math.min(1, my / Math.max(1, height)))
                                        const pct = Math.round(ratio * 100)
                                        appVolChip.localVol = pct
                                        popoutRoot.output.setAppVolume(popoutRoot.activeAppAudio.key, pct)
                                    }

                                    onPressed: function(mouse) { updateVolFromY(mouse.y) }
                                    onPositionChanged: function(mouse) { if (pressed) updateVolFromY(mouse.y) }
                                }

                                WheelHandler {
                                    acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                                    onWheel: function(event) {
                                        if (!popoutRoot.activeAppAudio) return
                                        const delta = event.angleDelta.y > 0 ? 5 : -5
                                        const pct = Math.max(0, Math.min(100, appVolChip.localVol + delta))
                                        appVolChip.localVol = pct
                                        popoutRoot.output.setAppVolume(popoutRoot.activeAppAudio.key, pct)
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // Track title (with marquee) and artist
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 3
                opacity: rightInfoCol.trackFade * rightInfoCol.sessionFade
                transform: Translate { x: rightInfoCol.trackSlideX; y: rightInfoCol.sessionSlideY }

                Item {
                    Layout.fillWidth: true
                    implicitHeight: popupTitleMarquee.implicitHeight
                    height: popupTitleMarquee.implicitHeight

                    MarqueeText {
                        id: popupTitleMarquee
                        width: parent.width
                        text: popoutRoot.mediaPlayer.title || qsTr("No Media")
                        font.family: popoutRoot.widgetTheme.popup.font.family
                        font.pixelSize: 16
                        font.bold: true
                        color: popupTitleArea.containsMouse ? popoutRoot.accentColor : popoutRoot.textColor
                        active: popupTitleArea.containsMouse || popoutRoot.mediaPlayer.playing
                    }

                    MouseArea {
                        id: popupTitleArea
                        anchors.fill: parent
                        z: 5
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: popoutRoot.openPlayerApp()
                    }
                }

                Text {
                    Layout.fillWidth: true
                    text: {
                        const parts = []
                        if (popoutRoot.mediaPlayer.artist) parts.push(popoutRoot.mediaPlayer.artist)
                        if (popoutRoot.mediaPlayer.albumTitle) parts.push(popoutRoot.mediaPlayer.albumTitle)
                        return parts.join(" • ") || qsTr("Unknown Artist")
                    }
                    font.family: popoutRoot.widgetTheme.popup.font.family
                    font.pixelSize: 11
                    elide: Text.ElideRight
                    color: popoutRoot.secondaryColor
                }
            }

            // Progress bar with hover timecode tooltip, smooth progression & YouTube-style circular thumb
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 3
                opacity: rightInfoCol.trackFade
                transform: Translate { x: rightInfoCol.trackSlideX }

                Item {
                    id: progressTrack
                    Layout.fillWidth: true
                    height: 16

                    readonly property bool isScrubbing: seekMouseArea.pressed
                    property real scrubRatio: 0
                    property real hoverRatio: 0
                    readonly property real displayRatio: {
                        if (isScrubbing) return scrubRatio
                        if (popoutRoot.mediaPlayer.duration <= 0) return 0
                        return Math.max(0, Math.min(1, popoutRoot.mediaPlayer.position / popoutRoot.mediaPlayer.duration))
                    }

                    // Floating timecode tooltip when hovering or scrubbing the seek bar
                    Rectangle {
                        visible: (seekMouseArea.containsMouse || progressTrack.isScrubbing) && popoutRoot.mediaPlayer.duration > 0
                        z: 10
                        y: -height - 4
                        x: {
                            const r = progressTrack.isScrubbing ? progressTrack.scrubRatio : progressTrack.hoverRatio
                            return Math.max(0, Math.min(parent.width - width, parent.width * r - width / 2))
                        }
                        implicitWidth: hoverTimeText.implicitWidth + 10
                        implicitHeight: hoverTimeText.implicitHeight + 4
                        radius: 6
                        color: Qt.darker(popoutRoot.pillColor, 1.2)
                        border.width: 1
                        border.color: Qt.alpha(popoutRoot.textColor, 0.16)

                        Text {
                            id: hoverTimeText
                            anchors.centerIn: parent
                            text: {
                                const r = progressTrack.isScrubbing ? progressTrack.scrubRatio : progressTrack.hoverRatio
                                return popoutRoot.formatTime(r * popoutRoot.mediaPlayer.duration)
                            }
                            font.family: popoutRoot.widgetTheme.popup.font.family
                            font.pixelSize: 9
                            font.bold: true
                            font.features: ({ "tnum": 1 })
                            color: popoutRoot.textColor
                        }
                    }

                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width
                        height: (seekMouseArea.containsMouse || progressTrack.isScrubbing) ? 5 : 3
                        radius: height / 2
                        color: Qt.alpha(popoutRoot.textColor, 0.16)
                        Behavior on height { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
                    }

                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width * progressTrack.displayRatio
                        height: (seekMouseArea.containsMouse || progressTrack.isScrubbing) ? 6 : 4
                        radius: height / 2
                        color: popoutRoot.accentColor
                        Behavior on width {
                            enabled: !progressTrack.isScrubbing
                            NumberAnimation { duration: 350; easing.type: Easing.OutCubic }
                        }
                        Behavior on height { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
                    }

                    // Clean vertical rectangular thumb that grows smoothly on hover/drag
                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        x: Math.max(0, Math.min(parent.width - width, parent.width * progressTrack.displayRatio - width / 2))
                        width: progressTrack.isScrubbing ? 6 : (seekMouseArea.containsMouse ? 5 : 4)
                        height: progressTrack.isScrubbing ? 16 : (seekMouseArea.containsMouse ? 15 : 11)
                        radius: width / 2
                        color: popoutRoot.accentColor

                        Behavior on x {
                            enabled: !progressTrack.isScrubbing
                            NumberAnimation { duration: 350; easing.type: Easing.OutCubic }
                        }
                        Behavior on width { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
                        Behavior on height { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
                    }

                    MouseArea {
                        id: seekMouseArea
                        anchors.fill: parent
                        hoverEnabled: true
                        enabled: popoutRoot.mediaPlayer.canSeek && popoutRoot.mediaPlayer.duration > 0
                        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor

                        function ratioFromX(mx: real): real {
                            return Math.max(0, Math.min(1, mx / Math.max(1, width)))
                        }

                        onEntered: progressTrack.hoverRatio = ratioFromX(mouseX)

                        onPressed: function(mouse) {
                            progressTrack.scrubRatio = ratioFromX(mouse.x)
                        }

                        onPositionChanged: function(mouse) {
                            const r = ratioFromX(mouse.x)
                            progressTrack.hoverRatio = r
                            if (pressed) {
                                progressTrack.scrubRatio = r
                            }
                        }

                        onReleased: function(mouse) {
                            const finalRatio = ratioFromX(mouse.x)
                            progressTrack.scrubRatio = finalRatio
                            if (popoutRoot.mediaPlayer.duration > 0 && popoutRoot.mediaPlayer.canSeek) {
                                popoutRoot.mediaPlayer.seek(popoutRoot.mediaPlayer.duration * finalRatio)
                            }
                        }
                    }
                }

                Item {
                    Layout.fillWidth: true
                    implicitHeight: elapsedText.implicitHeight

                    Text {
                        id: elapsedText
                        anchors.left: parent.left
                        text: popoutRoot.formatTime(progressTrack.isScrubbing ? (progressTrack.scrubRatio * popoutRoot.mediaPlayer.duration) : popoutRoot.mediaPlayer.position)
                        font.family: popoutRoot.widgetTheme.popup.font.family
                        font.pixelSize: 10
                        font.features: ({ "tnum": 1 })
                        color: popoutRoot.secondaryColor
                    }

                    Text {
                        anchors.right: parent.right
                        text: popoutRoot.formatTime(popoutRoot.mediaPlayer.duration)
                        font.family: popoutRoot.widgetTheme.popup.font.family
                        font.pixelSize: 10
                        font.features: ({ "tnum": 1 })
                        color: popoutRoot.secondaryColor
                    }
                }
            }

            // Bottom row of playback control buttons
            RowLayout {
                Layout.alignment: Qt.AlignHCenter
                spacing: 12

                PopoutControlBtn {
                    btnSize: 28
                    iconSize: 15
                    transparentBg: true
                    activeState: popoutRoot.mediaPlayer.shuffle
                    actionEnabled: popoutRoot.mediaPlayer.canShuffle
                    glyph: "shuffle"
                    onClicked: popoutRoot.mediaPlayer.toggleShuffle()
                }

                PopoutControlBtn {
                    btnSize: 32
                    iconSize: 18
                    transparentBg: true
                    actionEnabled: popoutRoot.mediaPlayer.canPrevious
                    glyph: "skip_previous"
                    onClicked: rightInfoCol.requestTrackSwitch(-1)
                }

                PopoutControlBtn {
                    btnSize: 38
                    iconSize: 20
                    highlighted: true
                    actionEnabled: popoutRoot.mediaPlayer.canPlayPause
                    glyph: popoutRoot.mediaPlayer.playing ? "pause" : "play_arrow"
                    onClicked: rightInfoCol.requestPlayPause()
                }

                PopoutControlBtn {
                    btnSize: 32
                    iconSize: 18
                    transparentBg: true
                    actionEnabled: popoutRoot.mediaPlayer.canNext
                    glyph: "skip_next"
                    onClicked: rightInfoCol.requestTrackSwitch(1)
                }

                PopoutControlBtn {
                    btnSize: 28
                    iconSize: 15
                    transparentBg: true
                    activeState: String(popoutRoot.mediaPlayer.repeat || "none") !== "none"
                    actionEnabled: popoutRoot.mediaPlayer.canRepeat
                    glyph: String(popoutRoot.mediaPlayer.repeat || "none") === "track" ? "repeat_one" : "repeat"
                    onClicked: popoutRoot.mediaPlayer.cycleRepeat()
                }
            }
        }
    }
}
