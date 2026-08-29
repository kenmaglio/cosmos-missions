<#
.SYNOPSIS
    Sync mission folder(s) from this repo's missions/ into the local Artemis Cosmos install.

.DESCRIPTION
    Mirrors each mission folder into the configured Cosmos missions directory via robocopy /MIR,
    so files removed from the repo are also removed from the deployed copy. Configure the target
    once in deploy.config.json (gitignored):
        { "cosmos_missions_dir": "C:/Games/Cosmos/data/missions" }

.PARAMETER Mission
    One or more mission folder names to sync. Omit to sync every mission under missions/.

.PARAMETER WhatIf
    List what would change without copying anything (robocopy /L).

.EXAMPLE
    ./scripts/deploy.ps1
.EXAMPLE
    ./scripts/deploy.ps1 -Mission MyMission
.EXAMPLE
    ./scripts/deploy.ps1 -WhatIf
#>
param(
    [string[]]$Mission,
    [switch]$WhatIf
)

$ErrorActionPreference = "Stop"

$RepoRoot = Split-Path -Parent $PSScriptRoot
$MissionsDir = Join-Path $RepoRoot "missions"
$ConfigPath = Join-Path $RepoRoot "deploy.config.json"

if (-not (Test-Path $ConfigPath)) {
    Write-Error "Missing deploy.config.json. Copy deploy.config.example.json and set cosmos_missions_dir."
    exit 1
}

$config = Get-Content $ConfigPath -Raw | ConvertFrom-Json
$TargetDir = $config.cosmos_missions_dir

if (-not (Test-Path $TargetDir -PathType Container)) {
    Write-Error "Configured cosmos_missions_dir does not exist: $TargetDir"
    exit 1
}

$names = if ($Mission) { $Mission } else {
    Get-ChildItem $MissionsDir -Directory | ForEach-Object { $_.Name }
}

if (-not $names) {
    Write-Host "No missions found in missions/."
    exit 0
}

$robocopyArgs = @("/MIR", "/NFL", "/NDL", "/NJH", "/NJS")
if ($WhatIf) { $robocopyArgs += "/L" }

$hadFailure = $false

foreach ($name in $names) {
    $src = Join-Path $MissionsDir $name
    if (-not (Test-Path $src -PathType Container)) {
        Write-Error "No such mission: $src"
        $hadFailure = $true
        continue
    }
    $dest = Join-Path $TargetDir $name

    robocopy $src $dest @robocopyArgs | Out-Null

    # robocopy exit codes 0-7 are success; 8+ indicate a real error.
    if ($LASTEXITCODE -ge 8) {
        Write-Error "robocopy failed for $name (exit code $LASTEXITCODE)"
        $hadFailure = $true
    } else {
        $verb = if ($WhatIf) { "Would sync" } else { "Synced" }
        Write-Host "$verb $name -> $dest"
    }
}

exit ($hadFailure ? 1 : 0)
