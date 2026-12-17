<#
.SYNOPSIS
    Collects network configuration and runs connectivity tests.
#>

function Get-NetworkDiagnostics {
    [CmdletBinding()]
    param(
        [string]$ExternalIp  = '8.8.8.8',
        [string]$DnsTestName = 'google.com'
    )

    $result = [PSCustomObject]@{
        Adapters       = @()
        IPAddresses    = @()
        DefaultGateway = $null
        DNSServers     = @()
        Tests          = [ordered]@{}
        Warnings       = @()
    }

    try {
        $adapters = Get-NetAdapter -ErrorAction Stop | Where-Object { $_.Status -eq 'Up' }
        foreach ($a in $adapters) {
            $result.Adapters += [PSCustomObject]@{
                Name        = $a.Name
                Description = $a.InterfaceDescription
                Status      = $a.Status
                LinkSpeed   = $a.LinkSpeed
                MacAddress  = $a.MacAddress
            }
        }
    }
    catch { $result.Warnings += "Could not enumerate adapters: $($_.Exception.Message)" }

    try {
        $ipConfig = Get-NetIPConfiguration -ErrorAction Stop |
                    Where-Object { $_.IPv4DefaultGateway -ne $null }
        foreach ($cfg in $ipConfig) {
            if ($cfg.IPv4Address)        { $result.IPAddresses += $cfg.IPv4Address.IPAddress }
            if ($cfg.IPv4DefaultGateway) { $result.DefaultGateway = $cfg.IPv4DefaultGateway.NextHop }
            if ($cfg.DNSServer) {
                foreach ($dns in $cfg.DNSServer) {
                    if ($dns.AddressFamily -eq 2) { $result.DNSServers += $dns.ServerAddresses }
                }
            }
        }
        $result.DNSServers = $result.DNSServers | Select-Object -Unique
    }
    catch { $result.Warnings += "Could not read IP configuration: $($_.Exception.Message)" }

    $result.Tests['GatewayPing'] = [PSCustomObject]@{
        Target = $result.DefaultGateway; Success = $false; Detail = 'No default gateway configured'
    }
    if ($result.DefaultGateway) {
        try {
            $ping = Test-Connection -ComputerName $result.DefaultGateway -Count 2 -Quiet -ErrorAction Stop
            $result.Tests['GatewayPing'] = [PSCustomObject]@{
                Target  = $result.DefaultGateway
                Success = [bool]$ping
                Detail  = if ($ping) { 'Gateway reachable' } else { 'Gateway did not respond (ICMP may be blocked)' }
            }
            if (-not $ping) { $result.Warnings += "Gateway $($result.DefaultGateway) did not respond to ping." }
        }
        catch {
            $result.Tests['GatewayPing'].Detail = "Ping failed: $($_.Exception.Message)"
            $result.Warnings += "Gateway test error: $($_.Exception.Message)"
        }
    }

    $result.Tests['ExternalPing'] = [PSCustomObject]@{
        Target = $ExternalIp; Success = $false; Detail = ''
    }
    try {
        $ping = Test-Connection -ComputerName $ExternalIp -Count 2 -Quiet -ErrorAction Stop
        $result.Tests['ExternalPing'] = [PSCustomObject]@{
            Target  = $ExternalIp
            Success = [bool]$ping
            Detail  = if ($ping) { 'External IP reachable' } else { 'External IP did not respond (ICMP may be blocked)' }
        }
        if (-not $ping) { $result.Warnings += "External IP $ExternalIp did not respond to ping." }
    }
    catch {
        $result.Tests['ExternalPing'].Detail = "Ping failed: $($_.Exception.Message)"
        $result.Warnings += "External ping error: $($_.Exception.Message)"
    }

    $result.Tests['DnsResolution'] = [PSCustomObject]@{
        Target = $DnsTestName; Success = $false; Detail = ''; Resolved = @()
    }
    try {
        $dns = Resolve-DnsName -Name $DnsTestName -Type A -ErrorAction Stop
        $ips = $dns | Where-Object { $_.QueryType -eq 'A' } | Select-Object -ExpandProperty IPAddress
        $result.Tests['DnsResolution'] = [PSCustomObject]@{
            Target   = $DnsTestName
            Success  = $true
            Detail   = 'DNS resolution successful'
            Resolved = $ips
        }
    }
    catch {
        $result.Tests['DnsResolution'].Detail = "DNS failed: $($_.Exception.Message)"
        $result.Warnings += "DNS resolution failed for $DnsTestName."
    }

    if (-not $result.Tests['GatewayPing'].Success -and -not $result.Tests['ExternalPing'].Success) {
        $result.Warnings += "Diagnosis: likely no network connectivity."
    }
    elseif ($result.Tests['GatewayPing'].Success -and -not $result.Tests['ExternalPing'].Success) {
        $result.Warnings += "Diagnosis: gateway reachable, external unreachable (ISP issue or ICMP blocked)."
    }
    elseif (-not $result.Tests['GatewayPing'].Success -and $result.Tests['ExternalPing'].Success) {
        $result.Warnings += "Diagnosis: external reachable, gateway silent (likely ICMP blocked)."
    }
    elseif (-not $result.Tests['DnsResolution'].Success) {
        $result.Warnings += "Diagnosis: internet reachable but DNS resolution failing."
    }

    return $result
}

if ($MyInvocation.InvocationName -ne '.') {
    Write-Host "`n===== NETWORK DIAGNOSTICS =====" -ForegroundColor Cyan
    $net = Get-NetworkDiagnostics
    $net.Adapters | Format-Table Name, Status, LinkSpeed, MacAddress -AutoSize
    Write-Host "IP Addresses : $($net.IPAddresses -join ', ')"
    Write-Host "Gateway      : $($net.DefaultGateway)"
    Write-Host "DNS Servers  : $($net.DNSServers -join ', ')"
    Write-Host "`nConnectivity Tests:"
    foreach ($key in $net.Tests.Keys) {
        $t = $net.Tests[$key]
        $status = if ($t.Success) { 'OK' } else { 'FAIL' }
        $color  = if ($t.Success) { 'Green' } else { 'Red' }
        Write-Host ("  {0,-15} -> {1,-20} [{2}] {3}" -f $key, $t.Target, $status, $t.Detail) -ForegroundColor $color
    }
    if ($net.Warnings.Count -gt 0) {
        foreach ($w in $net.Warnings) { Write-Warning $w }
    }
}