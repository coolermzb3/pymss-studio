[CmdletBinding()]
param(
    [switch]$NoProxy,
    [switch]$UpgradeCore
)

$ErrorActionPreference = "Stop"
Set-StrictMode -Version Latest

$root = Split-Path -Parent $PSScriptRoot
$runtimeEnvsDir = Join-Path $root "data\runtime-envs"
$runtimeDir = Join-Path $runtimeEnvsDir "cuda"
$runtimePython = Join-Path $runtimeDir "Scripts\python.exe"
$activeRuntimeFile = Join-Path $runtimeEnvsDir "active-runtime.json"
$worker = Join-Path $root "python\worker.py"
$stateFile = Join-Path $runtimeDir "pymss-runtime-state.json"
$cargoBin = Join-Path $env:USERPROFILE ".cargo\bin"

if (Test-Path -LiteralPath $cargoBin) {
    $env:Path = "$cargoBin;$env:Path"
}
if ($NoProxy) {
    Remove-Item Env:HTTP_PROXY, Env:HTTPS_PROXY, Env:ALL_PROXY -ErrorAction SilentlyContinue
    $env:NO_PROXY = "*"
}

foreach ($command in @("uv", "pnpm", "cargo")) {
    if (-not (Get-Command $command -ErrorAction SilentlyContinue)) {
        throw "Missing required command: $command"
    }
}

Push-Location $root
try {
    $bootstrapPython = (& uv python find 3.12 --no-project).Trim()
    if (-not (Test-Path -LiteralPath $bootstrapPython -PathType Leaf)) {
        throw "uv did not return a usable Python 3.12 interpreter: $bootstrapPython"
    }

    $env:UV_PROJECT_ENVIRONMENT = $runtimeDir
    if ($UpgradeCore) {
        & uv lock --upgrade-package pymss --upgrade-package pymss-core --python $bootstrapPython
        if ($LASTEXITCODE -ne 0) {
            throw "uv lock failed with exit code $LASTEXITCODE"
        }
    }
    & uv sync --locked --python $bootstrapPython
    if ($LASTEXITCODE -ne 0) {
        throw "uv sync failed with exit code $LASTEXITCODE"
    }

    & pnpm install --frozen-lockfile
    if ($LASTEXITCODE -ne 0) {
        throw "pnpm install failed with exit code $LASTEXITCODE"
    }

    $env:PYMSS_STUDIO_PYTHON = $bootstrapPython
    $env:PYMSS_STUDIO_BOOTSTRAP_PYTHON = $bootstrapPython
    $env:PYMSS_STUDIO_RUNTIME_ENVS_DIR = $runtimeEnvsDir
    $env:PYMSS_STUDIO_ACTIVE_RUNTIME_FILE = $activeRuntimeFile
    $env:PYMSS_STUDIO_DATA_ROOT = Join-Path $root "data"

    $runtimeInfoLines = @(& $runtimePython $worker runtime_info)
    if ($LASTEXITCODE -ne 0) {
        throw "The uv runtime probe failed with exit code $LASTEXITCODE"
    }
    $runtimeInfo = $runtimeInfoLines[-1] | ConvertFrom-Json
    if ($runtimeInfo.type -ne "runtime_info") {
        throw "Unexpected runtime probe event: $($runtimeInfo.type)"
    }
    $info = $runtimeInfo.payload
    if (-not $info.ready -or $info.torchBackend -ne "cuda" -or -not $info.acceleratorAvailable) {
        throw "CUDA runtime validation failed: ready=$($info.ready), torchBackend=$($info.torchBackend), acceleratorAvailable=$($info.acceleratorAvailable)"
    }

    $state = [ordered]@{
        backend = "cuda"
        manifestVersion = $info.manifestVersion
        stateVersion = 2
        installedAt = [DateTime]::UtcNow.ToString("yyyy-MM-ddTHH:mm:ssZ")
        pythonVersion = $info.pythonVersion
        torchVersion = $info.torchVersion
        torchBackend = $info.torchBackend
        acceleratorAvailable = [bool]$info.acceleratorAvailable
        packages = $info.packages
        packageVersions = $info.packageVersions
        pymssVersion = $info.pymssVersion
        pymssCoreVersion = $info.pymssCoreVersion
        managedBy = "uv"
    }
    $state | ConvertTo-Json -Depth 20 | Set-Content -LiteralPath $stateFile -Encoding utf8

    $activatePayloadFile = Join-Path $runtimeEnvsDir ".activate-runtime.json"
    try {
        '{"backend":"cuda"}' | Set-Content -LiteralPath $activatePayloadFile -Encoding ascii
        & $bootstrapPython $worker activate_runtime --payload $activatePayloadFile
        if ($LASTEXITCODE -ne 0) {
            throw "Studio runtime activation failed with exit code $LASTEXITCODE"
        }
    }
    finally {
        Remove-Item -LiteralPath $activatePayloadFile -ErrorAction SilentlyContinue
    }

    Write-Host "Windows development environment is ready."
    Write-Host "Runtime: $runtimePython"
    Write-Host "Start:   pnpm dev:windows"
}
finally {
    Pop-Location
}
