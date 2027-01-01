pragma ComponentBehavior: Bound

import QtQuick
import Yasb
import "../FrameWelcome"

// The app bar's apps, in the launcher's bottom panel or on the side bar: the favourites (kept in the theme's settings,
// in order, with dividers and their own icons), then the open apps that aren't one. Each item is
// { key, favorite, app (Start's), task (the window tracker's app), windows, divider, name, icon }.
QtObject {
    id: list

    property string screenName: ""
    property list<string> ignoreProcesses: []
    property bool showFavorites: ThemeSettings.appBarFavorites
    property bool showOpen: ThemeSettings.appBarOpen

    readonly property TaskbarApps tasks: TaskbarApps {
        screenName: list.screenName
        // komorebi cloaks the windows of the other workspaces; they stay listed
        onlyVisible: false
        ignoreProcesses: list.ignoreProcesses
    }
    // Start's apps, for the favourites' names, icons and launching
    readonly property LaunchpadApps launchpad: LaunchpadApps {}

    readonly property var appsById: {
        const map = {}
        for (const app of launchpad.apps)
            map[app.id] = app
        return map
    }
    // Favourites of apps since uninstalled are kept, but not shown
    readonly property var favorites: ThemeSettings.favorites.filter(f => isDivider(f.id) || appsById[f.id] !== undefined)
    // The window tracker's id of each Start app, as the tracker writes it: aumid:<id> for Store apps and apps that
    // set their own, path:<program> for the others
    readonly property var startIds: {
        const map = {}
        for (const app of launchpad.apps) {
            map["aumid:" + app.id.toLowerCase()] = app.id
            if (app.target !== "")
                map["path:" + app.target.toLowerCase()] = app.id
        }
        return map
    }

    readonly property var items: {
        const favoriteIds = showFavorites ? favorites.map(f => f.id) : []
        const running = {}
        const open = []
        for (const task of tasks.apps) {
            const startId = startOf(task)
            if (favoriteIds.includes(startId))
                (running[startId] = running[startId] ?? []).push(task)
            // A pinned app of YASB's own taskbar without windows stays, as the app bar showed it before
            else if (showOpen && (task.windows.length > 0 || task.pinned))
                open.push({ key: task.id, favorite: null, app: appsById[startId] ?? null, task: task,
                    windows: task.windows, divider: false, name: task.name || task.windows[0]?.title || "",
                    icon: iconUrl(task.icon) })
        }
        const shown = !showFavorites ? [] : favorites.map(f => {
            const divider = isDivider(f.id)
            const app = appsById[f.id]
            const found = running[f.id] ?? []
            return { key: f.id, favorite: f, app: app ?? null, task: found[0] ?? null,
                windows: [].concat(...found.map(t => t.windows)), divider: divider, name: divider ? "" : app.name,
                icon: divider ? "" : f.icon !== "" ? f.icon : appIcon(app) }
        })
        return shown.concat(open)
    }

    // Icon URLs end with the revision they were made in; these load them again once the icon is finished
    function iconUrl(url: string): string {
        return url ? url.replace(/\/\d+$/, "/" + tasks.iconRevision) : ""
    }

    function appIcon(app: var): string {
        return app ? app.icon.replace(/\/\d+$/, "/" + launchpad.iconRevision) : ""
    }

    // Start apps by their program's file name, when only one has it: apps whose windows carry an ID their Start
    // shortcut doesn't, such as portable Chromium browsers (Helium), are found by their program instead
    readonly property var startPrograms: {
        const map = {}
        for (const app of launchpad.apps) {
            const file = app.target.split(/[\\/]/).pop().toLowerCase()
            if (file.endsWith(".exe"))
                map[file] = map[file] === undefined ? app.id : ""
        }
        return map
    }

    // The Start app a tracked app is, "" when none is. Web apps a Chromium browser installed (IDs with _crx_) run
    // the browser's program too, but are apps of their own
    function startOf(task: var): string {
        const id = task.id.split("|")[0].toLowerCase()
        return startIds[id] ?? (id.includes("_crx_") ? "" : startPrograms[(task.windows[0]?.process ?? "").toLowerCase()])
            ?? ""
    }

    // Dividers are favourites with no app, an id of "divider-" and the time added
    function isDivider(id: string): bool {
        return id.startsWith("divider-")
    }

    function isFavorite(id: string): bool {
        return ThemeSettings.favorites.some(f => f.id === id)
    }

    function pin(id: string) {
        if (id !== "" && !isFavorite(id))
            ThemeSettings.set("favorites", ThemeSettings.favorites.concat([{ id: id, icon: "" }]))
    }

    function unpin(id: string) {
        ThemeSettings.set("favorites", ThemeSettings.favorites.filter(f => f.id !== id))
    }

    // Puts it before the shown favourite at that place among the others, or last
    function place(id: string, at: int) {
        const before = favorites.filter(f => f.id !== id)[at]
        const moved = ThemeSettings.favorites.find(f => f.id === id)
        const saved = ThemeSettings.favorites.filter(f => f.id !== id)
        saved.splice(before ? saved.findIndex(f => f.id === before.id) : saved.length, 0, moved)
        ThemeSettings.set("favorites", saved)
    }

    function addDivider(after: string) {
        const saved = ThemeSettings.favorites.slice()
        saved.splice(saved.findIndex(f => f.id === after) + 1, 0, { id: "divider-" + Date.now(), icon: "" })
        ThemeSettings.set("favorites", saved)
    }

    function setIcon(id: string, icon: string) {
        ThemeSettings.set("favorites", ThemeSettings.favorites.map(f => f.id === id ? { id: f.id, icon: icon } : f))
    }

    // Starts another one of the item's app
    function launch(item: var) {
        if (item.favorite)
            return launchpad.launch(item.favorite.id)
        // YASB starts an app that set its own ID through the Apps folder, or through the shortcut it found when pinned
        tasks.launch(item.task.id)
    }

    // Switches to its window: the one in front (which minimizes it), or else the last one opened; starts it without one
    function activate(item: var) {
        if (item.windows.length === 0)
            launch(item)
        else
            tasks.activate((item.windows.find(window => window.active) ?? item.windows[item.windows.length - 1]).hwnd)
    }
}
