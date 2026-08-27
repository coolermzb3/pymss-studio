[CmdletBinding()]
param()

$ErrorActionPreference = "Stop"
Set-StrictMode -Version Latest

$root = Split-Path -Parent $PSScriptRoot
$runtimeEnvsDir = Join-Path $root "data\runtime-envs"
$runtimePython = Join-Path $runtimeEnvsDir "cuda\Scripts\python.exe"
$activeRuntimeFile = Join-Path $runtimeEnvsDir "active-runtime.json"
$app = Join-Path $root "src-tauri\target\release\pymss-studio.exe"

if (-not (Test-Path -LiteralPath $runtimePython -PathType Leaf) -or -not (Test-Path -LiteralPath $activeRuntimeFile -PathType Leaf)) {
    throw "The uv-managed CUDA runtime is not configured. Run pnpm setup:windows first."
}
if (-not (Test-Path -LiteralPath $app -PathType Leaf)) {
    throw "The release executable is not built. Run pnpm tauri build --no-bundle first."
}
if (-not (Get-Command uv -ErrorAction SilentlyContinue)) {
    throw "Missing required command: uv"
}

$bootstrapPython = (& uv python find 3.12 --no-project).Trim()
if (-not (Test-Path -LiteralPath $bootstrapPython -PathType Leaf)) {
    throw "uv did not return a usable Python 3.12 interpreter: $bootstrapPython"
}

$env:PYMSS_STUDIO_PYTHON = $bootstrapPython
$env:PYMSS_STUDIO_RUNTIME_ENVS_DIR = $runtimeEnvsDir
$env:PYMSS_STUDIO_DATA_ROOT = Join-Path $root "data"

Start-Process -FilePath $app -WorkingDirectory (Split-Path -Parent $app)
