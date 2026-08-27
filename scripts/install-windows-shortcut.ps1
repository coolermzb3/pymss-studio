[CmdletBinding()]
param()

$ErrorActionPreference = "Stop"
Set-StrictMode -Version Latest

$root = Split-Path -Parent $PSScriptRoot
$launcher = Join-Path $PSScriptRoot "start-windows.ps1"
$hiddenLauncher = Join-Path $PSScriptRoot "start-windows-hidden.vbs"
$runtimeEnvironment = Join-Path $PSScriptRoot "windows-runtime-env.ps1"
$runtimePython = Join-Path $root "data\runtime-envs\cuda\Scripts\python.exe"
$app = Join-Path $root "src-tauri\target\release\pymss-studio.exe"
$icon = Join-Path $root "src-tauri\icons\icon.ico"
$pwsh = @(Get-Command pwsh -CommandType Application -ErrorAction Stop)[0].Source
$wscript = Join-Path $env:WINDIR "System32\wscript.exe"

foreach ($requiredFile in @($launcher, $hiddenLauncher, $runtimeEnvironment, $runtimePython, $app, $icon, $wscript)) {
    if (-not (Test-Path -LiteralPath $requiredFile -PathType Leaf)) {
        throw "Required file does not exist: $requiredFile"
    }
}

$desktop = [Environment]::GetFolderPath("Desktop")
$shortcutPath = Join-Path $desktop "Pymss Studio.lnk"
$shell = New-Object -ComObject WScript.Shell
$shortcut = $shell.CreateShortcut($shortcutPath)
$shortcut.TargetPath = $wscript
$shortcut.Arguments = "`"$hiddenLauncher`" `"$pwsh`""
$shortcut.WorkingDirectory = $root
$shortcut.IconLocation = "$icon,0"
$shortcut.Description = "Launch Pymss Studio with the uv-managed CUDA runtime"
$shortcut.Save()

Write-Host "Desktop shortcut created: $shortcutPath"
