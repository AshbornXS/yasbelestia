import QtQuick
import Yasb
import Yasb.Bar

// Keeps the theme in the wallpaper's colours, like Caelestia's dynamic scheme: it reads Windows' wallpaper (which
// Wallpaper Engine also sets, as a picture of what it shows) every few seconds and runs matugen/apply.ps1 when it
// changes. The script runs matugen with the scheme and mode picked in FrameUtilities (kept in matugen/scheme.txt),
// which writes themes/matugen.qml and recolours tacky-borders.
// It takes no room on the bar.
Item {
    id: sync

    required property BarBase bar
    // On every screen's bar, but only the main screen's runs matugen
    readonly property bool primary: Qt.application.screens.length > 0 && Qt.application.screens[0].name === bar.screenName

    // Seconds between looks at the wallpaper
    // Wallpaper Engine itself takes about 6 s to update Windows' wallpaper after a change
    property int checkInterval: 1
    property string script: decodeURIComponent(Qt.resolvedUrl("../../matugen/apply.ps1").toString().replace("file:///", ""))

    property string wallpaper: ""

    implicitWidth: 0
    implicitHeight: 0

    Process {
        command: ["reg", "query", "HKCU\\Control Panel\\Desktop", "/v", "WallPaper"]
        interval: sync.checkInterval * 1000
        active: sync.primary
        onFinished: {
            const match = /WallPaper\s+REG_SZ\s+(.+)/.exec(output)
            const path = match ? match[1].trim() : ""
            if (path !== "" && path !== sync.wallpaper) {
                sync.wallpaper = path
                generate.run()
            }
        }
    }

    Process {
        id: generate

        command: ["powershell.exe", "-NoProfile", "-NonInteractive", "-ExecutionPolicy", "Bypass", "-File", sync.script]
        onFailed: console.warn("matugen failed:", error)
    }
}
