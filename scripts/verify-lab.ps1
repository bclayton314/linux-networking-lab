
# Linux Networking Laboratory - Step 25
# Run from the root of your repository: .\scripts\verify-lab.ps1
# Read-only checks: this script does not modify containers, routes, or firewall rules.

$ErrorActionPreference = 'Continue'
$passed = 0
$failed = 0
$warnings = 0

function Invoke-LabCommand {
    param([string[]]$Arguments)
    $result = & docker @Arguments 2>&1
    $code = $LASTEXITCODE
    return @{
        Code = $code
        Text = ($result | Out-String).Trim()
    }
}

function Assert-Check {
    param([string]$Name, [bool]$Success, [string]$Details)
    if ($Success) {
        $script:passed++
        Write-Host "PASS  $Name" -ForegroundColor Green
    } else {
        $script:failed++
        Write-Host "FAIL  $Name" -ForegroundColor Red
        if ($Details) { Write-Host "      $Details" }
    }
}

function Write-WarningCheck {
    param([string]$Name, [string]$Details)
    $script:warnings++
    Write-Host "WARN  $Name" -ForegroundColor Yellow
    if ($Details) { Write-Host "      $Details" }
}

Write-Host "`nLinux Networking Laboratory - Verification`n" -ForegroundColor Cyan

$running = Invoke-LabCommand @('compose','ps','--status','running','--services')
if ($running.Code -ne 0) {
    Write-Host "Docker Compose is unavailable: $($running.Text)" -ForegroundColor Red
    exit 1
}
$serviceNames = @($running.Text -split '\s+' | Where-Object { $_ })
foreach ($service in @('client','server','isolated','router')) {
    Assert-Check "$service container is running" ($serviceNames -contains $service) 'Try: docker compose up -d'
}
if ($failed -gt 0) {
    Write-Host "`nStart all services before continuing." -ForegroundColor Yellow
    exit 1
}

$dns = Invoke-LabCommand @('compose','exec','-T','client','getent','hosts','server')
Assert-Check 'Client resolves server hostname' ($dns.Code -eq 0) $dns.Text

$http = Invoke-LabCommand @('compose','exec','-T','client','curl','-fsSI','--max-time','5','http://server:8000/')
Assert-Check 'Client receives successful HTTP response' ($http.Code -eq 0) $http.Text

$icmp = Invoke-LabCommand @('compose','exec','-T','client','ping','-c','2','-W','2','server')
Assert-Check 'Client can ping server' ($icmp.Code -eq 0) $icmp.Text

$firewall = Invoke-LabCommand @('compose','exec','-T','server','nft','list','table','inet','lab_server')
Assert-Check 'Version-controlled server firewall is loaded' ($firewall.Code -eq 0 -and $firewall.Text -match 'tcp dport 8000') $firewall.Text

$blocked = Invoke-LabCommand @('compose','exec','-T','client','nc','-z','-w','2','server','9999')
Assert-Check 'Unapproved TCP port 9999 cannot be connected to' ($blocked.Code -ne 0) 'Unexpected TCP connection succeeded on port 9999.'

$isolatedDns = Invoke-LabCommand @('compose','exec','-T','client','getent','hosts','isolated')
Assert-Check 'Isolated-only hostname not visible to client DNS' ($isolatedDns.Code -ne 0) 'Unexpectedly resolved isolated from lab_net.'

# Static routes from Step 19 are intentionally a warning until route automation is built.
$isolatedIpResult = Invoke-LabCommand @('compose','exec','-T','isolated','hostname','-I')
$isolatedIp = @($isolatedIpResult.Text -split '\s+' | Where-Object { $_ }) | Select-Object -First 1
if ($isolatedIpResult.Code -eq 0 -and $isolatedIp) {
    $route = Invoke-LabCommand @('compose','exec','-T','client','ip','route','get',$isolatedIp)
    if ($route.Code -eq 0 -and $route.Text -match '\bvia\b') {
        Write-Host 'INFO  Client has a next-hop route toward isolated (confirm router IP manually).' -ForegroundColor Cyan
    } else {
        Write-WarningCheck 'Inter-subnet static route not detected' 'Step 19 routes are still manual; container recreation may remove them.'
    }
} else {
    Write-WarningCheck 'Could not examine inter-subnet route' 'Check the isolated container IP address.'
}

Write-Host ("`nResult: {0} passed, {1} failed, {2} warning(s)." -f $passed, $failed, $warnings) -ForegroundColor Cyan
if ($failed -gt 0) { exit 1 }
exit 0
