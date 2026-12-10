# Linux Networking Laboratory
# From any directory: powershell.exe -File .\scripts\setup-lab.ps1
# Starts/builds the lab, installs dynamic routes, and verifies infrastructure.
# Intended for a trusted LOCAL Docker Desktop environment.

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

$projectRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$routeScript = Join-Path $PSScriptRoot 'configure-routes.ps1'
$verifyScript = Join-Path $PSScriptRoot 'verify-lab.ps1'

function Invoke-External {
    param(
        [string]$Program,
        [string[]]$Arguments
    )
    & $Program @Arguments
    if ($LASTEXITCODE -ne 0) {
        throw "$Program $($Arguments -join ' ') failed (exit code $LASTEXITCODE)."
    }
}

function Invoke-LocalScript {
    param([string]$Path)
    Write-Host "`nRunning $([IO.Path]::GetFileName($Path))..." -ForegroundColor Cyan
    # Child scripts currently call exit 0/1; launching in a child PowerShell
    # prevents their exit statements from ending this setup script.
    Invoke-External -Program 'powershell.exe' -Arguments @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', $Path)
}

try {
    Push-Location $projectRoot
    Write-Host "`nLinux Networking Laboratory - Setup" -ForegroundColor Cyan
    Write-Host "Repository: $projectRoot"

    foreach ($file in @('compose.yaml', 'nginx/default.conf', 'firewall/server.nft',
                        'certs/localhost.crt', 'certs/localhost.key')) {
        if (-not (Test-Path (Join-Path $projectRoot $file) -PathType Leaf)) {
            throw "Missing '$file'. Follow the earlier lab setup steps; for certificates, regenerate the local certificate from Step 29."
        }
    }
    foreach ($script in @($routeScript, $verifyScript)) {
        if (-not (Test-Path $script -PathType Leaf)) {
            throw "Missing script: $script"
        }
    }

    Write-Host "`n[1/5] Checking Docker Engine..." -ForegroundColor Cyan
    Invoke-External -Program 'docker' -Arguments @('info', '--format', '{{.ServerVersion}}')

    Write-Host "`n[2/5] Validating Compose configuration..." -ForegroundColor Cyan
    Invoke-External -Program 'docker' -Arguments @('compose', 'config', '-q')

    Write-Host "`n[3/5] Building and starting services..." -ForegroundColor Cyan
    Invoke-External -Program 'docker' -Arguments @('compose', 'up', '-d', '--build')

    Write-Host "`n[4/5] Applying cross-network routes..." -ForegroundColor Cyan
    Invoke-LocalScript -Path $routeScript

    Write-Host "`n[5/5] Verifying lab connectivity and firewall..." -ForegroundColor Cyan
    # Allow a brief startup window for application listeners and DNS after
    # Compose starts containers, particularly on slower laptops.
    $verified = $false
    for ($attempt = 1; $attempt -le 5; $attempt++) {
        & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $verifyScript
        if ($LASTEXITCODE -eq 0) {
            $verified = $true
            break
        }
        if ($attempt -lt 5) {
            Write-Host "Verification attempt $attempt failed; retrying..." -ForegroundColor Yellow
            Start-Sleep -Seconds 3
        }
    }
    if (-not $verified) { throw 'Infrastructure verification failed. See the checks above.' }

    Write-Host "`nVerifying HTTPS proxy (local self-signed certificate)..." -ForegroundColor Cyan
    # -k is deliberately limited to this local self-signed development test.
    Invoke-External -Program 'curl.exe' -Arguments @('-k', '-f', '-sS', '--max-time', '10', '-o', 'NUL', 'https://localhost:8443/')

    Write-Host "`nPASS: Lab setup and checks completed successfully." -ForegroundColor Green
    Write-Host 'HTTP:  http://localhost:8080/'
    Write-Host 'HTTPS: https://localhost:8443/ (self-signed certificate)'
    exit 0
}
catch {
    Write-Host "`nFAIL: $($_.Exception.Message)" -ForegroundColor Red
    Write-Host 'For details: docker compose ps; docker compose logs --tail 40' -ForegroundColor Yellow
    exit 1
}
finally {
    Pop-Location
}
