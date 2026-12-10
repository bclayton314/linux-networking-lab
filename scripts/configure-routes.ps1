# Linux Networking Laboratory
# Run from repository root: .\scripts\configure-routes.ps1
# Requires NET_ADMIN on client and isolated services.
# Only modifies the specific cross-network routes inside these two containers.

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

function Invoke-Docker {
    param([string[]]$ArgsList)
    $output = & docker @ArgsList 2>&1
    if ($LASTEXITCODE -ne 0) {
        throw "docker $($ArgsList -join ' ') failed: $($output | Out-String)"
    }
    return ($output | Out-String).Trim()
}

function Get-ServiceInfo {
    param([string]$Service)
    $id = Invoke-Docker -ArgsList @('compose', 'ps', '-q', $Service)
    if (-not $id) { throw "Service '$Service' is not running. Run docker compose up -d first." }
    $details = Invoke-Docker -ArgsList @('inspect', $id) | ConvertFrom-Json
    $container = @($details)[0]
    if ($container.State.Running -ne $true) { throw "Service '$Service' is not running." }
    return $container
}

function Get-IPv4Subnet {
    param([string]$NetworkId)
    $data = Invoke-Docker -ArgsList @('network', 'inspect', $NetworkId) | ConvertFrom-Json
    $network = @($data)[0]
    $subnet = @($network.IPAM.Config | Where-Object { $_.Subnet -match '^\d{1,3}(\.\d{1,3}){3}/\d+$' } | Select-Object -First 1)
    if ($subnet.Count -eq 0) { throw "No IPv4 subnet found for Docker network $NetworkId" }
    return $subnet[0].Subnet
}

function Get-Endpoint {
    param($Container, [string]$NetworkId)
    foreach ($property in $Container.NetworkSettings.Networks.PSObject.Properties) {
        if ($property.Value.NetworkID -eq $NetworkId) { return $property.Value }
    }
    throw "Network $NetworkId is not attached to $($Container.Name)"
}

try {
    $client = Get-ServiceInfo -Service 'client'
    $isolated = Get-ServiceInfo -Service 'isolated'
    $router = Get-ServiceInfo -Service 'router'

    # Identify each network by matching its Docker network ID to the router.
    $clientNetworks = @($client.NetworkSettings.Networks.PSObject.Properties | ForEach-Object { $_.Value.NetworkID })
    $isolatedNetworks = @($isolated.NetworkSettings.Networks.PSObject.Properties | ForEach-Object { $_.Value.NetworkID })
    $routerNetworks = @($router.NetworkSettings.Networks.PSObject.Properties | ForEach-Object { $_.Value.NetworkID })

    $networkA = @($clientNetworks | Where-Object { $routerNetworks -contains $_ })
    $networkB = @($isolatedNetworks | Where-Object { $routerNetworks -contains $_ })
    if ($networkA.Count -ne 1 -or $networkB.Count -ne 1 -or $networkA[0] -eq $networkB[0]) {
        throw 'Expected client and isolated on distinct networks, each attached to router.'
    }

    $subnetA = Get-IPv4Subnet -NetworkId $networkA[0]
    $subnetB = Get-IPv4Subnet -NetworkId $networkB[0]
    $routerA = (Get-Endpoint -Container $router -NetworkId $networkA[0]).IPAddress
    $routerB = (Get-Endpoint -Container $router -NetworkId $networkB[0]).IPAddress
    $clientIP = (Get-Endpoint -Container $client -NetworkId $networkA[0]).IPAddress
    $isolatedIP = (Get-Endpoint -Container $isolated -NetworkId $networkB[0]).IPAddress

    Write-Host "Network A: $subnetA (router: $routerA; client: $clientIP)"
    Write-Host "Network B: $subnetB (router: $routerB; isolated: $isolatedIP)"

    $forwarding = Invoke-Docker -ArgsList @('compose', 'exec', '-T', 'router', 'cat', '/proc/sys/net/ipv4/ip_forward')
    if ($forwarding -ne '1') { throw 'Router IPv4 forwarding is disabled.' }

    # ip route replace is safe to rerun and does not change default routes.
    Invoke-Docker -ArgsList @('compose', 'exec', '-T', 'client', 'ip', 'route', 'replace', $subnetB, 'via', $routerA) | Out-Null
    Invoke-Docker -ArgsList @('compose', 'exec', '-T', 'isolated', 'ip', 'route', 'replace', $subnetA, 'via', $routerB) | Out-Null

    $outbound = Invoke-Docker -ArgsList @('compose', 'exec', '-T', 'client', 'ip', 'route', 'get', $isolatedIP)
    $return = Invoke-Docker -ArgsList @('compose', 'exec', '-T', 'isolated', 'ip', 'route', 'get', $clientIP)
    if ($outbound -notmatch "via\s+$([regex]::Escape($routerA))\b") { throw "Unexpected client route: $outbound" }
    if ($return -notmatch "via\s+$([regex]::Escape($routerB))\b") { throw "Unexpected return route: $return" }

    Write-Host 'PASS: Both routes point to the correct router interfaces.' -ForegroundColor Green
    $ping = Invoke-Docker -ArgsList @('compose', 'exec', '-T', 'client', 'ping', '-c', '3', '-W', '2', $isolatedIP)
    Write-Host $ping
    Write-Host 'PASS: Cross-network connectivity verified.' -ForegroundColor Green
    exit 0
}
catch {
    Write-Host "FAIL: $($_.Exception.Message)" -ForegroundColor Red
    exit 1
}
