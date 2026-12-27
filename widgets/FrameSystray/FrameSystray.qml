pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Yasb
import Yasb.Bar
import Yasb.Themes

// System tray for the bar: pinned icons sit on the bar, the rest show in the bar's shared panel (Popout.qml, via
// `property Component popout`). Left/right/middle click go to the app, like the Windows tray. The pin on an icon in
// the panel pins it to the bar; Ctrl+click an icon, on the bar or in the panel, to pin or unpin it. Drag icons to reorder them, or between the bar and the
// panel to pin or unpin them; YASB keeps the order (drag and drop as in YASB's own Systray widget).
Item {
    id: root

    component Settings: QtObject {
        required property Theme theme

        // App icons never shown, by program name without .exe, such as ["discord", "OneDrive"]
        property var hideIcons: []
        // Windows' own battery, volume and network icons
        property bool showBattery: false
        property bool showVolume: false
        property bool showNetwork: false
        // Icon size and the space between icons on the bar, in pixels
        property int iconSize: 18
        property int iconSpacing: 8
        // The panel: icons per row, and the padding around each icon
        property int popoutColumns: 5
        property int popoutCellPadding: 8
        property color textColor: theme.colors.text
        property color secondaryColor: theme.colors.textSecondary
        property color tertiaryColor: theme.colors.textTertiary
        property color hoverColor: theme.colors.hover
        property real hoverRadius: 8
        property font popupFont
        popupFont.family: theme.popup.font.family
        popupFont.pixelSize: 12
    }

    // A flashing tray icon can leave the YASB model for half a second. Keep its
    // last image and grid cell across that gap, even while the panel is closed.
    component TrayRows: Instantiator {
        readonly property ListModel icons: ListModel {}
        delegate: QtObject {
            required property int index
            required property int iconId
            required property string source
            required property string tip
            onIndexChanged: Qt.callLater(root.syncTray)
            onIconIdChanged: Qt.callLater(root.syncTray)
            onSourceChanged: Qt.callLater(root.syncTray)
            onTipChanged: Qt.callLater(root.syncTray)
        }
        onObjectAdded: Qt.callLater(root.syncTray)
        onObjectRemoved: Qt.callLater(root.syncTray)

        function snapshot(): var {
            const rows = []
            for (let i = 0; i < count; ++i) {
                const item = objectAt(i)
                if (item && item.source)
                    rows.push({iconId: item.iconId, source: item.source, tip: item.tip,
                               liveIndex: i, missingUntil: 0, alertUntil: 0})
            }
            return rows
        }

        function update(rows: var, live: var, now: real): real {
            const oldIds = new Set()
            const tips = new Set()
            const ambiguous = new Set()
            for (let i = 0; i < icons.count; ++i) {
                const old = icons.get(i)
                oldIds.add(old.iconId)
                if (tips.has(old.tip))
                    ambiguous.add(old.tip)
                tips.add(old.tip)
            }

            let deadline = Infinity
            const held = []
            for (let i = icons.count - 1; i >= 0; --i) {
                const old = icons.get(i)
                let next = rows.find(row => row.iconId === old.iconId)
                // Explorer can assign a new ID when an icon comes back. Only
                // match a unique tooltip and never take another live icon's ID.
                if (!next && !live.has(old.iconId) && old.tip && !ambiguous.has(old.tip)) {
                    const candidates = rows.filter(row => row.tip === old.tip)
                    if (candidates.length === 1 && !oldIds.has(candidates[0].iconId)) {
                        next = candidates[0]
                        icons.setProperty(i, "iconId", next.iconId)
                    }
                }
                if (next) {
                    next.alertUntil = old.missingUntil ? now + root.holdMs : old.alertUntil > now ? old.alertUntil : 0
                    if (next.alertUntil)
                        deadline = Math.min(deadline, next.alertUntil)
                    continue
                }

                // Moving between the bar and the panel must take effect immediately.
                const until = old.missingUntil || now + root.holdMs
                if (live.has(old.iconId) || until <= now) {
                    icons.remove(i)
                    for (const item of held)
                        --item.index
                    continue
                }
                deadline = Math.min(deadline, until)
                held.push({index: i, row: {iconId: old.iconId, source: old.source, tip: old.tip,
                    liveIndex: -1, missingUntil: until, alertUntil: old.alertUntil}})
            }
            for (const item of held.reverse())
                rows.splice(item.index, 0, item.row)

            // Preserve delegates, hover and drag state when only an image changes.
            for (let i = 0; i < rows.length; ++i) {
                const row = rows[i]
                let j = i
                while (j < icons.count && icons.get(j).iconId !== row.iconId)
                    ++j
                if (j === icons.count)
                    icons.insert(i, row)
                else {
                    if (j !== i)
                        icons.move(j, i, 1)
                    icons.set(i, row)
                }
            }
            return deadline
        }
    }

    readonly property int holdMs: 1300
    TrayRows { id: barFeed; model: tray.pinnedIcons }
    TrayRows { id: panelFeed; model: tray.unpinnedIcons }
    // Keep the same Qt image-cache entry alive if the panel first opens mid-flash.
    Instantiator {
        model: panelFeed.icons
        delegate: Image {
            required property var model
            visible: false
            sourceSize: Qt.size(root.settings.iconSize * 2, root.settings.iconSize * 2)
            source: model.source
        }
    }

    Timer { id: expiry; onTriggered: root.syncTray() }

    function syncTray() {
        const now = Date.now()
        const pinnedRows = barFeed.snapshot()
        const hiddenRows = panelFeed.snapshot()
        const live = new Set(pinnedRows.concat(hiddenRows).map(row => row.iconId))
        const deadline = Math.min(barFeed.update(pinnedRows, live, now), panelFeed.update(hiddenRows, live, now))
        if (isFinite(deadline)) {
            expiry.interval = Math.max(1, deadline - now)
            expiry.restart()
        } else {
            expiry.stop()
        }
    }

    // One tray icon, used on the bar and in the panel
    component TrayIcon: Item {
        id: cell

        required property var model
        property int padding: 0
        // In the panel, where a pin shows on the icon under the pointer
        property bool inPanel: false

        implicitWidth: root.settings.iconSize + padding * 2
        implicitHeight: root.settings.iconSize + padding * 2

        Rectangle {
            anchors.fill: parent
            radius: root.settings.hoverRadius
            color: root.settings.hoverColor
            visible: hover.hovered && !root.dragging
        }

        Image {
            anchors.centerIn: parent
            width: root.settings.iconSize
            height: root.settings.iconSize
            source: cell.model.source
            sourceSize: Qt.size(root.settings.iconSize * 2, root.settings.iconSize * 2)
            fillMode: Image.PreserveAspectFit
            smooth: true
        }

        // A steady dot replaces the app's repeated show/hide animation.
        Rectangle {
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: Math.max(0, cell.padding - 2)
            width: 7
            height: 7
            radius: 4
            color: root.theme.colors.accent
            border.color: root.theme.colors.background
            visible: cell.model.alertUntil > 0 && !pin.visible
        }

        // Pins the icon to the bar
        Rectangle {
            id: pin

            anchors.top: parent.top
            anchors.right: parent.right
            width: 16
            height: 16
            radius: 8
            visible: cell.inPanel && hover.hovered && !root.dragging
            color: root.theme.colors.accent
            Accessible.role: Accessible.Button
            Accessible.name: qsTr("Pin %1 to the bar").arg(cell.model.tip)

            Text {
                anchors.centerIn: parent
                text: "keep"
                color: root.theme.colors.textOnAccent
                font.family: root.theme.popup.iconFont.family
                font.pixelSize: 12
            }
        }

        Drag.active: dragHandler.active
        Drag.dragType: Drag.Automatic
        Drag.supportedActions: Qt.MoveAction
        Drag.keys: [root.mimeType]
        Drag.mimeData: ({ [root.mimeType]: String(cell.model.iconId) })
        Drag.imageSource: cell.model.source
        Drag.imageSourceSize: Qt.size(root.settings.iconSize, root.settings.iconSize)
        Drag.hotSpot: Qt.point(root.settings.iconSize / 2, root.settings.iconSize / 2)
        Drag.onDragStarted: root.dragging = true
        Drag.onDragFinished: root.dragging = false
        opacity: Drag.active ? 0.3 : 1

        HoverHandler {
            id: hover

            cursorShape: Qt.PointingHandCursor
            // The icon's name shows in the panel's header while the pointer is on it
            onHoveredChanged: {
                if (hovered)
                    root.hoverTip = cell.model.tip
                else if (root.hoverTip === cell.model.tip)
                    root.hoverTip = ""
            }
        }

        // A tap during the blank frame is valid only for this same icon.
        readonly property bool missing: model.liveIndex < 0
        property var pendingTap: null
        function activate(button: int, toggle: bool) {
            if (missing)
                pendingTap = {id: model.iconId, button, toggle}
            else if (toggle)
                tray.togglePinned(model.iconId)
            else
                tray.click(model.iconId, button)
        }
        onMissingChanged: {
            if (!missing && pendingTap) {
                const tap = pendingTap
                pendingTap = null
                if (model.iconId === tap.id)
                    activate(tap.button, tap.toggle)
            }
        }

        TapHandler {
            id: tap

            acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
            onTapped: (point, button) => {
                const onPin = pin.visible && pin.contains(pin.mapFromItem(cell, tap.point.position))
                cell.activate(button, button === Qt.LeftButton && (onPin || (tap.point.modifiers & Qt.ControlModifier)))
            }
        }

        DragHandler {
            id: dragHandler

            target: null
            acceptedButtons: Qt.LeftButton
        }
    }

    required property BarBase bar
    readonly property Theme theme: bar.theme
    readonly property Settings settings: Settings {
        theme: root.theme
    }

    property string hoverTip: ""
    readonly property string mimeType: "application/x-yasb-systray-icon"
    // While an icon is dragged, from the bar or the panel
    property bool dragging: false

    // The drop index in repeater order, including the dragged icon. Icons run by row or column
    function dropIndex(repeater: Repeater, area: Item, x: real, y: real, inColumns: bool): int {
        let liveCount = 0
        for (let index = 0; index < repeater.count; ++index) {
            const icon = repeater.itemAt(index)
            if (!icon || icon.missing)
                continue
            liveCount = icon.model.liveIndex + 1
            const point = icon.mapFromItem(area, x, y)
            const along = inColumns ? point.y : point.x
            const across = inColumns ? point.x : point.y
            const length = inColumns ? icon.height : icon.width
            const thickness = inColumns ? icon.width : icon.height
            if (across < 0 || (across < thickness && along < length / 2))
                return icon.model.liveIndex
        }
        return liveCount
    }

    function dropIcon(drop: var, pinned: bool, repeater: Repeater, area: Item, inColumns: bool) {
        const iconId = parseInt(drop.getDataAsString(mimeType))
        tray.moveIcon(iconId, pinned, dropIndex(repeater, area, drop.x, drop.y, inColumns))
        drop.accept(Qt.MoveAction)
        // Moving to the other list destroys the dragged icon before its Drag.onDragFinished runs
        dragging = false
    }
    // Read by Popout.qml (with the patch): keeps the panel open while an app's tray menu is showing
    readonly property bool keepOpen: tray.menuOpen || dragging

    // Points away from the bar, toward where the panel opens
    readonly property string chevron: bar.edge === "left" ? "chevron_right"
        : bar.edge === "right" ? "chevron_left"
        : bar.edge === "bottom" ? "expand_less" : "expand_more"

    property Component popout: Component {
        // The panel's icons, under a drop area as big as the panel's contents
        Item {
            implicitWidth: panelColumn.implicitWidth
            implicitHeight: panelColumn.implicitHeight

            DropArea {
                anchors.fill: parent
                keys: [root.mimeType]
                onDropped: drop => root.dropIcon(drop, false, hiddenIcons, this, false)
            }

        ColumnLayout {
            id: panelColumn

            anchors.fill: parent
            spacing: 8

            GridLayout {
                id: hiddenGrid

                visible: panelFeed.icons.count > 0
                columns: root.settings.popoutColumns
                rowSpacing: 0
                columnSpacing: 0

                Repeater {
                    id: hiddenIcons

                    model: panelFeed.icons

                    delegate: TrayIcon {
                        padding: root.settings.popoutCellPadding
                        inPanel: true
                    }
                }
            }

            Text {
                visible: panelFeed.icons.count === 0
                text: root.dragging ? "Drop here to hide it" : "No hidden icons"
                color: root.settings.tertiaryColor
                font.family: root.settings.popupFont.family
                font.pixelSize: 12
            }

            // The icon's name under the pointer, or how to pin, on one line that scrolls when it's longer
            Item {
                id: tipLine

                Layout.preferredWidth: hiddenGrid.implicitWidth
                implicitHeight: tip.implicitHeight
                visible: panelFeed.icons.count > 0
                clip: true

                Text {
                    id: tip

                    readonly property real overflow: Math.max(0, implicitWidth - tipLine.width)

                    text: root.hoverTip || qsTr("Pin an icon with its pin or by dragging it to the bar; Ctrl+click it there to unpin")
                    color: root.settings.tertiaryColor
                    font.family: root.settings.popupFont.family
                    font.pixelSize: 10
                    // Starts over from the left for each new text
                    onTextChanged: {
                        x = 0
                        if (scroll.running)
                            scroll.restart()
                    }

                    // There and back, with a pause at each end; speed of about 30 pixels a second
                    SequentialAnimation on x {
                        id: scroll

                        running: tip.overflow > 0 && tipLine.visible
                        loops: Animation.Infinite
                        PauseAnimation { duration: 1200 }
                        NumberAnimation { to: -tip.overflow; duration: tip.overflow * 33 }
                        PauseAnimation { duration: 1200 }
                        NumberAnimation { to: 0; duration: tip.overflow * 33 }
                    }
                }
            }
        }
        }
    }

    implicitWidth: group.implicitWidth
    implicitHeight: group.implicitHeight + (bar.vertical ? 8 : 0)

    SystrayModel {
        id: tray

        screenName: root.bar.screenName
        hideIcons: root.settings.hideIcons
        showBattery: root.settings.showBattery
        showVolume: root.settings.showVolume
        showNetwork: root.settings.showNetwork
    }

    // Apps add their icons when Explorer asks; ones that added them before YASB (re)started are asked again, once
    Timer {
        interval: 5000
        running: true
        onTriggered: tray.refresh()
    }

    DropArea {
        anchors.fill: group
        anchors.margins: -4
        keys: [root.mimeType]
        onDropped: drop => root.dropIcon(drop, true, pinnedIcons, this, root.bar.vertical)
    }

    GridLayout {
        id: group

        anchors.centerIn: parent
        flow: root.bar.vertical ? GridLayout.TopToBottom : GridLayout.LeftToRight
        columns: root.bar.vertical ? 1 : 1000
        rows: root.bar.vertical ? 1000 : 1
        rowSpacing: root.settings.iconSpacing
        columnSpacing: root.settings.iconSpacing

        Repeater {
            id: pinnedIcons

            model: barFeed.icons

            delegate: TrayIcon {
                Layout.alignment: Qt.AlignCenter
            }
        }

        // Also the hover target for the panel when no icon is pinned
        Text {
            Layout.alignment: Qt.AlignCenter
            visible: panelFeed.icons.count > 0
            text: root.chevron
            color: root.theme.colors.text
            font.family: root.theme.bar.iconFont.family
            font.weight: root.theme.bar.iconFont.weight
            font.pixelSize: root.theme.bar.iconFont.pixelSize
        }
    }
}
