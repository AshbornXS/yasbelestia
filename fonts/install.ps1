# Installs the theme's fonts in Windows for this user, without administrator rights. The welcome guide runs it on the
# first start and after each update. Fonts already installed are skipped; prints how many went in.
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System; using System.Runtime.InteropServices;
public static class FontApi {
    [DllImport("gdi32.dll", CharSet = CharSet.Unicode)] public static extern int AddFontResource(string file);
    [DllImport("user32.dll")] public static extern IntPtr SendMessageTimeout(IntPtr h, uint m, UIntPtr w, IntPtr l, uint f, uint t, out UIntPtr r);
}
"@
$installed = (New-Object System.Drawing.Text.InstalledFontCollection).Families.Name
$target = Join-Path $env:LOCALAPPDATA 'Microsoft\Windows\Fonts'
$key = 'HKCU:\Software\Microsoft\Windows NT\CurrentVersion\Fonts'
New-Item $target -ItemType Directory -Force | Out-Null
$added = 0
foreach ($font in @(@{ Family = 'Rubik'; File = 'Rubik-VariableFont_wght.ttf' },
                    @{ Family = 'Material Symbols Rounded'; File = 'MaterialSymbolsRounded.ttf' })) {
    if ($installed -contains $font.Family) { continue }
    $path = Join-Path $target $font.File
    Copy-Item (Join-Path $PSScriptRoot $font.File) $path -Force
    New-ItemProperty $key -Name "$($font.Family) (TrueType)" -Value $path -PropertyType String -Force | Out-Null
    if ([FontApi]::AddFontResource($path) -eq 0) { throw "Windows didn't take $($font.File)" }
    $added++
}
# Tells open apps the fonts changed (WM_FONTCHANGE to every window)
$result = [UIntPtr]::Zero
[void][FontApi]::SendMessageTimeout([IntPtr]0xffff, 0x1D, [UIntPtr]::Zero, [IntPtr]::Zero, 2, 5000, [ref]$result)
$added
