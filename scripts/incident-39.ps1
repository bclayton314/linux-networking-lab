# Step 39: controlled incident launcher for the Docker networking laboratory.
# Use -Reset to reverse the injected incident.
# This script changes ONLY the original `server` Compose service.
# Avoid inspecting the implementation until after your diagnosis if you want a blind exercise.
[CmdletBinding()]
param([switch]$Reset)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
# If downloaded inside the repository scripts/ directory, use its parent as project root.
$repo = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
if (-not (Test-Path (Join-Path $repo 'compose.yaml'))) {
    throw 'Place incident-39.ps1 inside the repository scripts/ directory before running.'
}
Push-Location $repo
try {
    $id = & docker compose ps -q server
    if ($LASTEXITCODE -ne 0 -or -not $id) {
        throw 'Original server service is missing. Run .\scripts\setup-lab.ps1 before injecting.'
    }
    if ($Reset) {
        & docker compose unpause server
        if ($LASTEXITCODE -ne 0) { throw 'Unable to reset incident. Inspect docker compose ps server.' }
        Write-Host 'Incident reset. Verify connectivity using your usual diagnostics.' -ForegroundColor Green
    } else {
        & docker compose pause server
        if ($LASTEXITCODE -ne 0) { throw 'Unable to inject incident.' }
        Write-Host 'Incident 39 is active. Begin with the reported symptoms and investigate.' -ForegroundColor Yellow
    }
} finally { Pop-Location }
