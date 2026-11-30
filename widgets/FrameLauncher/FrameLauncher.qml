pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Shapes
import Yasb
import Yasb.Bar
import Yasb.Themes

// Quick Launch's search in a panel that grows up out of a bottom bar, opened with a hotkey; text only, no icons.
// It takes no room on the bar. Type to search, arrows pick a result, Enter runs it, Escape closes.
Item {
    id: launcher

    required property BarBase bar
    readonly property Theme theme: bar.theme

    property string hotkey: "alt+space"
    property int panelWidth: 480
    property int rowHeight: 40
    // Results shown before the list scrolls
    property int visibleRows: 8
    property int maxResults: 50
    // Each search provider as Quick Launch names it: on or off, its prefix ("*" for none), its order, its options.
    // Quick Launch turns on any provider left out, so every one is listed.
    property var providers: ({
        apps: { enabled: true, prefix: "*", priority: 0, show_recent: true, max_recent: 10, show_description: true },
        file_search: { enabled: true, prefix: "/", priority: 0, backend: "disk", show_path: true, show_preview: false },
        calculator: { enabled: true, prefix: "=", priority: 0 },
        system_commands: { enabled: true, prefix: ">", priority: 0 },
        web_search: { enabled: true, prefix: "?", priority: 0, engine: "google", custom_engines: [], remove_engines: [] },
        bookmarks: { enabled: false },
        clipboard_history: { enabled: false },
        color: { enabled: false },
        binance: { enabled: false },
        currency: { enabled: false },
        dev_tools: { enabled: false },
        emoji: { enabled: false },
        hacker_news: { enabled: false },
        ip_info: { enabled: false },
        kill_process: { enabled: false },
        port_viewer: { enabled: false },
        settings: { enabled: false },
        snippets: { enabled: false },
        ssh: { enabled: false },
        unit_converter: { enabled: false },
        window_switcher: { enabled: false },
        windows_terminal: { enabled: false },
        world_clock: { enabled: false },
        vscode: { enabled: false },
        github_notifications: { enabled: false },
        wsl: { enabled: false }
    })
    property string placeholder: qsTr("")
    // The curves where the panel meets the bar, its top corners and the space around its contents
    property real fillet: 18
    property real cornerRadius: 24
    property real padding: 16
    property int spatialDuration: 450
    property list<real> spatialCurve: [0.38, 1.21, 0.22, 1, 1, 1]
    property int fadeDuration: 220
    property color panelColor: theme.colors.background
    property color textColor: theme.colors.text
    property color secondaryColor: theme.colors.textSecondary
    property color placeholderColor: theme.colors.textTertiary
    property color selectedColor: theme.colors.selected
    property color hoverColor: theme.colors.hover
    property color dividerColor: theme.colors.divider
    property color selectedBorderColor: theme.colors.border
    property font queryFont
    queryFont.family: theme.popup.font.family
    queryFont.pixelSize: 22
    property font resultFont
    resultFont.family: theme.popup.font.family
    resultFont.pixelSize: 14
    property font descriptionFont
    descriptionFont.family: theme.popup.font.family
    descriptionFont.pixelSize: 11

    implicitWidth: 0
    implicitHeight: 0

    function toggle() {
        if (panel.visible && !exit.running)
            close()
        else
            open()
    }

    function open() {
        exit.stop()
        panel.framesUntilHidden = 0
        field.text = ""
        search.search("")
        list.currentIndex = 0
        panel.place()
        panel.show()
        panel.raise()
        search.activate(panel)
        field.forceActiveFocus()
        enter.restart()
    }

    function close() {
        if (!panel.visible || exit.running)
            return
        enter.stop()
        exit.restart()
    }

    function select(step: int) {
        let row = list.currentIndex
        for (let i = 0; i < list.count; i++) {
            row = Math.max(0, Math.min(list.count - 1, row + step))
            if (!(list.itemAtIndex(row) as ResultRow)?.separator)
                break
        }
        list.currentIndex = row
    }

    component ResultRow: Rectangle {
        id: row

        required property int index
        required property string title
        required property string description
        required property bool separator
        required property bool loading

        width: ListView.view.width
        height: separator ? 14 : launcher.rowHeight
        radius: 8
        border.color: launcher.selectedBorderColor
        border.width: ListView.isCurrentItem ? 1 : 0
        color: !separator && ListView.isCurrentItem ? launcher.selectedColor
            : rowHover.hovered && !separator ? launcher.hoverColor : "transparent"

        Rectangle {
            visible: row.separator
            anchors.verticalCenter: parent.verticalCenter
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: 10
            anchors.rightMargin: 10
            height: 1
            color: launcher.dividerColor
        }

        Column {
            visible: !row.separator
            anchors.verticalCenter: parent.verticalCenter
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: 12
            anchors.rightMargin: 12

            Text {
                width: parent.width
                text: row.loading ? qsTr("Searching…") : row.title
                elide: Text.ElideRight
                color: launcher.textColor
                font.family: launcher.resultFont.family
                font.pixelSize: launcher.resultFont.pixelSize
            }

            Text {
                width: parent.width
                visible: text !== "" && !row.loading
                text: row.description
                elide: Text.ElideMiddle
                color: launcher.secondaryColor
                font.family: launcher.descriptionFont.family
                font.pixelSize: launcher.descriptionFont.pixelSize
            }
        }

        HoverHandler {
            id: rowHover
        }

        TapHandler {
            enabled: !row.separator
            onTapped: {
                row.ListView.view.currentIndex = row.index
                search.execute(row.index)
            }
        }
    }

    Hotkey {
        keys: launcher.hotkey
        onActivated: launcher.toggle()
    }

    QuickLaunchSearch {
        id: search

        maxResults: launcher.maxResults
        providers: launcher.providers
        onCloseRequested: launcher.close()
        onQueryRequested: text => {
            field.text = text
            search.search(text)
        }
    }

    Window {
        id: panel

        property real reveal: 0
        property real contentsShown: 0
        property int framesUntilHidden: 0
        // From the number of results, since a list with no height creates no rows to measure
        readonly property real listHeight: Math.min(list.count, launcher.visibleRows) * launcher.rowHeight
        readonly property real targetDepth: field.height + (list.count > 0 ? listHeight + 12 : 0) + 2 * launcher.padding
        property real depth: targetDepth
        readonly property real shownDepth: Math.max(0, depth * reveal)
        readonly property real start: launcher.fillet
        readonly property real length: launcher.panelWidth

        Behavior on depth {
            enabled: panel.visible
            NumberAnimation { duration: launcher.spatialDuration; easing.type: Easing.BezierSpline; easing.bezierCurve: launcher.spatialCurve }
        }

        // Centered on the screen, standing on the bar, tall enough for the deepest panel and its overshoot
        function place() {
            const origin = launcher.bar.mapToGlobal(0, 0)
            width = launcher.panelWidth + 2 * launcher.fillet
            height = Math.ceil((launcher.visibleRows * launcher.rowHeight + field.height + 12 + 2 * launcher.padding) * 1.15)
            x = Math.round(origin.x + (launcher.bar.width - width) / 2)
            y = Math.round(origin.y) - height + 1
        }

        function point(along: real, across: real): string {
            return `${along} ${height - across}`
        }

        function arc(radius: real, sweep: int, along: real, across: real): string {
            return `A ${radius} ${radius} 0 0 ${sweep} ${point(along, across)}`
        }

        // The panel with a curve into the bar at each end; a shallow panel is a rounded mound rising out of the bar
        function outline(): string {
            const d = shownDepth, s = start, l = length
            if (d <= 0 || l <= 0)
                return ""
            const f = launcher.fillet
            const c = Math.min(launcher.cornerRadius, l / 2)
            const reach = f + c
            const run = d >= reach ? reach : Math.sqrt(reach * reach - (reach - d) * (reach - d))
            const meetAlong = run * f / reach
            const meetAcross = f + (d - c - f) * f / reach
            const first = s + c, last = s + l - c
            const path = [`M ${point(first - run, 0)}`]
            if (d >= reach)
                path.push(arc(f, 0, s, f), `L ${point(s, d - c)}`)
            else
                path.push(arc(f, 0, first - run + meetAlong, meetAcross))
            path.push(arc(c, 1, first, d), `L ${point(last, d)}`)
            if (d >= reach)
                path.push(arc(c, 1, s + l, d - c), `L ${point(s + l, f)}`)
            else
                path.push(arc(c, 1, last + run - meetAlong, meetAcross))
            path.push(arc(f, 0, last + run, 0), "Z")
            return path.join(" ")
        }

        function finishHiding() {
            hide()
            reveal = 0
            contentsShown = 0
            search.deactivate()
        }

        onActiveChanged: {
            if (!active && visible)
                launcher.close()
        }
        onAfterAnimating: {
            if (framesUntilHidden === 0)
                return
            if (--framesUntilHidden === 0)
                finishHiding()
            else
                update()
        }

        transientParent: null
        flags: Qt.Tool | Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint | Qt.NoDropShadowWindowHint
        color: "transparent"
        title: "Frame Launcher"

        ParallelAnimation {
            id: enter

            NumberAnimation { target: panel; property: "reveal"; to: 1; duration: launcher.spatialDuration; easing.type: Easing.BezierSpline; easing.bezierCurve: launcher.spatialCurve }
            NumberAnimation { target: panel; property: "contentsShown"; to: 1; duration: launcher.fadeDuration; easing.type: Easing.OutCubic }
        }

        ParallelAnimation {
            id: exit

            NumberAnimation { target: panel; property: "reveal"; to: 0; duration: launcher.spatialDuration * 0.7; easing.type: Easing.InCubic }
            NumberAnimation { target: panel; property: "contentsShown"; to: 0; duration: launcher.fadeDuration * 0.7; easing.type: Easing.InCubic }
            onFinished: {
                panel.framesUntilHidden = 2
                panel.update()
            }
        }

        // A press beside the panel closes it
        MouseArea {
            anchors.fill: parent
            onPressed: mouse => {
                if (!body.contains(mapToItem(body, mouse.x, mouse.y)))
                    launcher.close()
            }
        }

        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                fillColor: launcher.panelColor
                strokeWidth: -1

                PathSvg {
                    path: panel.outline()
                }
            }
        }

        // The panel's body; the contents sit at its top, so they rise out of the bar with it
        Item {
            id: body

            x: panel.start
            y: panel.height - height
            width: panel.length
            height: panel.shownDepth
            clip: true

            Column {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: launcher.padding
                spacing: 12
                opacity: panel.contentsShown

                TextField {
                    id: field

                    width: parent.width
                    placeholderText: launcher.placeholder
                    placeholderTextColor: launcher.placeholderColor
                    color: launcher.textColor
                    font: launcher.queryFont
                    leftPadding: 8
                    background: Item {}
                    onTextEdited: {
                        search.search(text)
                        list.currentIndex = 0
                    }
                    Keys.onPressed: event => {
                        if (event.key === Qt.Key_Down || event.key === Qt.Key_Up)
                            launcher.select(event.key === Qt.Key_Down ? 1 : -1)
                        else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter)
                            search.execute(list.currentIndex)
                        else if (event.key === Qt.Key_Escape)
                            launcher.close()
                        else
                            return
                        event.accepted = true
                    }
                }

                ListView {
                    id: list

                    width: parent.width
                    height: panel.listHeight
                    visible: count > 0
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    model: search.results
                    delegate: ResultRow {}
                    ScrollBar.vertical: ScrollBar {
                        visible: false
                    }
                }
            }
        }
    }
}
