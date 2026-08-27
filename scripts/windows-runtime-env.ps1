$root = Split-Path -Parent $PSScriptRoot
$runtimeEnvsDir = Join-Path $root "data\runtime-envs"
$runtimePython = Join-Path $runtimeEnvsDir "cuda\Scripts\python.exe"
$activeRuntimeFile = Join-Path $runtimeEnvsDir "active-runtime.json"

if (-not (Test-Path -LiteralPath $runtimePython -PathType Leaf) -or -not (Test-Path -LiteralPath $activeRuntimeFile -PathType Leaf)) {
    throw "The uv-managed CUDA runtime is not configured. Run pnpm setup:windows first."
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
