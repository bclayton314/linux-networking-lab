# Linux Networking Laboratory
# Read-only integration tests for Docker Compose networking infrastructure.
# Requires Windows PowerShell 5.1+ or PowerShell 7, Docker Desktop and running lab.
# Run: .\scripts\test-infrastructure.ps1

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
$root = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$script:passed = 0
$script:failed = 0
$script:warnings = 0


function Invoke-Docker {
    param([string[]]$Arguments)

    # Some Docker commands write normal diagnostic output to stderr.
    # Capture that output without treating it as a terminating error.
    $ErrorActionPreference = 'Continue'

    $output = & docker @Arguments 2>&1
    $code = $LASTEXITCODE

    return @{
        Code = $code
        Text = ($output | Out-String).Trim()
    }
}


function Assert-Lab {
    param([string]$Name, [bool]$OK, [string]$Detail = '')
    if ($OK) {
        $script:passed++
        Write-Host "PASS  $Name" -ForegroundColor Green
    } else {
        $script:failed++
        Write-Host "FAIL  $Name" -ForegroundColor Red
        if ($Detail) { Write-Host "      $Detail" }
    }
}

function Warn-Lab {
    param([string]$Name, [string]$Detail)
    $script:warnings++
    Write-Host "WARN  $Name`n      $Detail" -ForegroundColor Yellow
}

function Get-Container {
    param([string]$Service)
    $id = Invoke-Docker -Arguments @('compose', 'ps', '-q', $Service)
    if ($id.Code -ne 0 -or -not $id.Text) { throw "Service '$Service' not found/running." }
    $r = Invoke-Docker -Arguments @('inspect', $id.Text)
    if ($r.Code -ne 0) { throw "Cannot inspect '$Service': $($r.Text)" }
    return @($r.Text | ConvertFrom-Json)[0]
}

function Get-SharedRouterEndpoint {
    param($Endpoint, $Router)
    $endpointIds = @($Endpoint.NetworkSettings.Networks.PSObject.Properties | ForEach-Object { $_.Value.NetworkID })
    foreach ($p in $Router.NetworkSettings.Networks.PSObject.Properties) {
        if ($endpointIds -contains $p.Value.NetworkID) { return $p.Value }
    }
    throw "Router doesn't share a network with $($Endpoint.Name)."
}

try {
    Push-Location $root
    Write-Host "`nLinux Networking Laboratory - Infrastructure Tests (Step 33)`n" -ForegroundColor Cyan

    $compose = Invoke-Docker -Arguments @('compose', 'config', '-q')
    Assert-Lab 'Compose configuration is valid' ($compose.Code -eq 0) $compose.Text
    if ($compose.Code -ne 0) { throw 'Cannot continue with invalid Compose configuration.' }

    $expected = @('client','server','isolated','router','proxy','backend-a','backend-b')
    $running = Invoke-Docker -Arguments @('compose','ps','--status','running','--services')
    if ($running.Code -ne 0) { throw "Cannot query Compose services: $($running.Text)" }
    $runningServices = @($running.Text -split '\s+' | Where-Object { $_ })
    foreach ($service in $expected) {
        Assert-Lab "$service running" ($runningServices -contains $service) 'Run .\scripts\setup-lab.ps1'
    }
    if ($script:failed -gt 0) { throw 'Required containers are not running.' }

    $nginx = Invoke-Docker -Arguments @('compose','exec','-T','proxy','nginx','-t')
    Assert-Lab 'Nginx configuration syntax' ($nginx.Code -eq 0) $nginx.Text

    $firewall = Invoke-Docker -Arguments @('compose','exec','-T','server','nft','list','table','inet','lab_server')
    $policyOK = ($firewall.Code -eq 0 -and
        $firewall.Text -match 'hook input' -and
        $firewall.Text -match 'policy drop' -and
        $firewall.Text -match 'ct state established,related' -and
        $firewall.Text -match 'tcp dport 8000.*accept')
    Assert-Lab 'Firewall: default deny, established traffic and HTTP allow' $policyOK $firewall.Text

    $client = Get-Container -Service 'client'
    $isolated = Get-Container -Service 'isolated'
    $router = Get-Container -Service 'router'
    $routerOnA = Get-SharedRouterEndpoint -Endpoint $client -Router $router
    $routerOnB = Get-SharedRouterEndpoint -Endpoint $isolated -Router $router
    $clientIP = @($client.NetworkSettings.Networks.PSObject.Properties)[0].Value.IPAddress
    $isolatedIP = @($isolated.NetworkSettings.Networks.PSObject.Properties)[0].Value.IPAddress

    $forwarding = Invoke-Docker -Arguments @('compose','exec','-T','router','cat','/proc/sys/net/ipv4/ip_forward')
    Assert-Lab 'Router IPv4 forwarding enabled' ($forwarding.Code -eq 0 -and $forwarding.Text -eq '1') $forwarding.Text

    $outbound = Invoke-Docker -Arguments @('compose','exec','-T','client','ip','-4','route','get',$isolatedIP)
    $return = Invoke-Docker -Arguments @('compose','exec','-T','isolated','ip','-4','route','get',$clientIP)
    $correctOutbound = ($outbound.Code -eq 0 -and $outbound.Text -match "via\s+$([regex]::Escape($routerOnA.IPAddress))\b")
    $correctReturn = ($return.Code -eq 0 -and $return.Text -match "via\s+$([regex]::Escape($routerOnB.IPAddress))\b")
    Assert-Lab 'Client uses actual router next hop' $correctOutbound $outbound.Text
    Assert-Lab 'Isolated uses actual router return hop' $correctReturn $return.Text

    $ping = Invoke-Docker -Arguments @('compose','exec','-T','client','ping','-c','2','-W','2',$isolatedIP)
    Assert-Lab 'Cross-subnet ICMP reaches isolated' ($ping.Code -eq 0) $ping.Text

    $dns = Invoke-Docker -Arguments @('compose','exec','-T','client','getent','ahostsv4','backend-a')
    Assert-Lab 'Docker DNS resolves backend-a' ($dns.Code -eq 0) $dns.Text
    $dns2 = Invoke-Docker -Arguments @('compose','exec','-T','client','getent','ahostsv4','backend-b')
    Assert-Lab 'Docker DNS resolves backend-b' ($dns2.Code -eq 0) $dns2.Text

    $isolation = Invoke-Docker -Arguments @('compose','exec','-T','client','getent','hosts','isolated')
    Assert-Lab 'Isolated hostname absent from client DNS' ($isolation.Code -ne 0) $isolation.Text

    foreach ($backend in @('backend-a','backend-b')) {
        $detail = Get-Container -Service $backend
        $status = if ($null -ne $detail.State.Health) { [string]$detail.State.Health.Status } else { '(no healthcheck)' }
        Assert-Lab "$backend Docker health is healthy" ($status -eq 'healthy') $status
    }

    $http = Invoke-Docker -Arguments @('compose','exec','-T','client','curl','-fsSI','--max-time','8','http://proxy:8080/')
    Assert-Lab 'HTTP proxy responds successfully' ($http.Code -eq 0 -and $http.Text -match 'HTTP/\S+ 200') $http.Text

    $https = & curl.exe -k -fsS --max-time 8 'https://localhost:8443/' 2>&1
    $httpsCode = $LASTEXITCODE
    Assert-Lab 'HTTPS proxy responds successfully (local self-signed cert)' ($httpsCode -eq 0) ($https | Out-String).Trim()

    $identities = @()
    $requestErrors = @()
    for ($i = 0; $i -lt 12; $i++) {
        $r = Invoke-Docker -Arguments @('compose','exec','-T','client','curl','-fsS','--max-time','5','http://proxy:8080/')
        if ($r.Code -ne 0) { $requestErrors += "request $($i + 1): $($r.Text)" }
        if ($r.Text -match 'Response from (backend-[ab])') { $identities += $Matches[1] }
    }
    Assert-Lab 'Load balancer answers 12 test requests' ($requestErrors.Count -eq 0) ($requestErrors -join '; ')
    Assert-Lab 'Both backends served requests' (($identities -contains 'backend-a') -and ($identities -contains 'backend-b')) ("Observed: " + ($identities -join ', '))

    Write-Host ("`nSummary: {0} passed, {1} failed, {2} warning(s)." -f $script:passed,$script:failed,$script:warnings) -ForegroundColor Cyan
    if ($script:failed -gt 0) { exit 1 }
    exit 0
}
catch {
    Write-Host "`nERROR: $($_.Exception.Message)" -ForegroundColor Red
    exit 1
}
finally {
    Pop-Location
}
