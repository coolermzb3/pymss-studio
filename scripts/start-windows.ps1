[CmdletBinding()]
param()

$ErrorActionPreference = "Stop"
Set-StrictMode -Version Latest

. (Join-Path $PSScriptRoot "windows-runtime-env.ps1")

$app = Join-Path $root "src-tauri\target\release\pymss-studio.exe"

if (-not (Test-Path -LiteralPath $app -PathType Leaf)) {
    throw "The release executable is not built. Run pnpm tauri build --no-bundle first."
}

Start-Process -FilePath $app -WorkingDirectory (Split-Path -Parent $app)
