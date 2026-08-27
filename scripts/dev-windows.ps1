[CmdletBinding()]
param()

$ErrorActionPreference = "Stop"
Set-StrictMode -Version Latest

$root = Split-Path -Parent $PSScriptRoot
$runtimeEnvsDir = Join-Path $root "data\runtime-envs"
$runtimePython = Join-Path $runtimeEnvsDir "cuda\Scripts\python.exe"
$activeRuntimeFile = Join-Path $runtimeEnvsDir "active-runtime.json"
$cargoBin = Join-Path $env:USERPROFILE ".cargo\bin"

if (Test-Path -LiteralPath $cargoBin) {
    $env:Path = "$cargoBin;$env:Path"
}
if (-not (Test-Path -LiteralPath $runtimePython -PathType Leaf) -or -not (Test-Path -LiteralPath $activeRuntimeFile -PathType Leaf)) {
    throw "The uv-managed CUDA runtime is not configured. Run pnpm setup:windows first."
}

$bootstrapPython = (& uv python find 3.12 --no-project).Trim()
$env:PYMSS_STUDIO_PYTHON = $bootstrapPython
$env:PYMSS_STUDIO_RUNTIME_ENVS_DIR = $runtimeEnvsDir
$env:PYMSS_STUDIO_DATA_ROOT = Join-Path $root "data"

Push-Location $root
try {
    & pnpm tauri dev
    exit $LASTEXITCODE
}
finally {
    Pop-Location
}
