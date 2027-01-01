# Lists Wallpaper Engine's wallpapers for FrameWallpapers as JSON: { items: [{ title, preview, project, folder }],
# selected: { Monitor0: folder, ... } }. Only the ones in the playlist named -Playlist (made in Wallpaper Engine) are
# listed; without that playlist, all Workshop subscriptions, your own projects and the bundled ones are. Ones without
# a preview picture are left out. Its folder, found when -Engine is left out, comes with them as engine; -Where prints
# only that folder, "" without Wallpaper Engine.
param([string]$Engine = '', [string]$Playlist = '', [switch]$Where)

# Wallpaper Engine notes where it runs from; Steam where it installed it, in any library
if (-not $Engine) {
    $exe = (Get-ItemProperty 'HKCU:\Software\WallpaperEngine' -ErrorAction SilentlyContinue).installPath
    $Engine = if ($exe -and (Test-Path -LiteralPath $exe)) { Split-Path $exe } else {
        (Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\Steam App 431960',
            'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\Steam App 431960' -ErrorAction SilentlyContinue |
            Select-Object -First 1).InstallLocation }
    if (-not $Engine) { $Engine = '' }
}
if ($Where) { $Engine -replace '\\', '/'; exit }
if (-not $Engine) { '{"items":[],"selected":{},"engine":""}'; exit }

[Console]::OutputEncoding = [Text.Encoding]::UTF8
$workshop = Join-Path (Split-Path (Split-Path $Engine)) 'workshop\content\431960'
$roots = @($workshop, (Join-Path $Engine 'projects\myprojects'), (Join-Path $Engine 'projects\defaultprojects'))

$config = $null
try { $config = Get-Content -LiteralPath (Join-Path $Engine 'config.json') -Raw -Encoding UTF8 | ConvertFrom-Json } catch {}

# The playlist's wallpaper folders, if it exists
$only = $null
if ($Playlist -and $config) {
    foreach ($user in $config.PSObject.Properties) {
        $list = @($user.Value.general.playlists) | Where-Object { $_.name -eq $Playlist } | Select-Object -First 1
        if ($list) { $only = @($list.items | ForEach-Object { (Split-Path $_) -replace '\\', '/' }) }
    }
}

$items = foreach ($root in $roots) {
    if (-not (Test-Path -LiteralPath $root)) { continue }
    foreach ($dir in Get-ChildItem -LiteralPath $root -Directory) {
        if ($only -and ($only -notcontains ($dir.FullName -replace '\\', '/'))) { continue }
        $projectFile = Join-Path $dir.FullName 'project.json'
        try { $project = Get-Content -LiteralPath $projectFile -Raw -Encoding UTF8 | ConvertFrom-Json } catch { continue }
        if (-not $project.preview) { continue }
        $preview = Join-Path $dir.FullName $project.preview
        if (-not (Test-Path -LiteralPath $preview)) { continue }
        [pscustomobject]@{
            title   = if ($project.title) { [string]$project.title } else { $dir.Name }
            preview = $preview -replace '\\', '/'
            project = $projectFile -replace '\\', '/'
            folder  = $dir.FullName -replace '\\', '/'
        }
    }
}

# What each monitor shows, from Wallpaper Engine's settings
$selected = @{}
if ($config) {
    foreach ($user in $config.PSObject.Properties) {
        $chosen = $user.Value.general.wallpaperconfig.selectedwallpapers
        if (-not $chosen) { continue }
        foreach ($monitor in $chosen.PSObject.Properties) {
            if ($monitor.Value.file) { $selected[$monitor.Name] = (Split-Path $monitor.Value.file) -replace '\\', '/' }
        }
    }
}

@{ items = @($items | Sort-Object title); selected = $selected; engine = $Engine -replace '\\', '/' } | ConvertTo-Json -Depth 4 -Compress
