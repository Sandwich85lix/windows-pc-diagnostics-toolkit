<#
.SYNOPSIS
    Windows PC Diagnostics Toolkit - main menu.
#>

$scriptDir   = Split-Path -Parent $MyInvocation.MyCommand.Path
$projectRoot = Split-Path -Parent $scriptDir
$reportsDir  = Join-Path $projectRoot 'reports'

if (-not (Test-Path $reportsDir)) {
    New-Item -ItemType Directory -Path $reportsDir -Force | Out-Null
}

. (Join-Path $scriptDir 'system-info.ps1')
. (Join-Path $scriptDir 'storage-check.ps1')
. (Join-Path $scriptDir 'network-check.ps1')
. (Join-Path $scriptDir 'health-check.ps1')

function Write-DiagnosticReport {
    param([string]$Path, [string]$Content)
    try {
        $Content | Out-File -FilePath $Path -Encoding UTF8
        Write-Host "Report saved: $Path" -ForegroundColor Green
    }
    catch { Write-Error "Failed to write report: $($_.Exception.Message)" }
}

function Build-ReportBody {
    param(
        [switch]$IncludeSystem,
        [switch]$IncludeStorage,
        [switch]$IncludeNetwork,
        [switch]$IncludeHealth
    )

    $lines = New-Object System.Collections.Generic.List[string]
    $lines.Add('=' * 60)
    $lines.Add('WINDOWS PC DIAGNOSTICS TOOLKIT - DIAGNOSTIC REPORT')
    $lines.Add('=' * 60)
    $lines.Add("Generated : $(Get-Date)")
    $lines.Add("Computer  : $env:COMPUTERNAME")
    $lines.Add("User      : $env:USERNAME")
    $lines.Add('')

    if ($IncludeSystem) {
        $lines.Add('--- SYSTEM INFORMATION ---')
        try {
            $sys = Get-SystemInformation
            if ($sys) { $lines.Add(($sys | Format-List | Out-String).TrimEnd()) }
            else { $lines.Add('ERROR: System information could not be collected.') }
        }
        catch { $lines.Add("ERROR: $($_.Exception.Message)") }
        $lines.Add('')
    }

    if ($IncludeStorage) {
        $lines.Add('--- STORAGE DIAGNOSTICS ---')
        try {
            $st = Get-StorageDiagnostics
            if ($st.Drives.Count -gt 0) {
                $lines.Add(($st.Drives | Format-Table -AutoSize | Out-String).TrimEnd())
            }
            else { $lines.Add('No fixed drives detected.') }
            if ($st.Warnings.Count -gt 0) {
                $lines.Add('Warnings:')
                foreach ($w in $st.Warnings) { $lines.Add("  - $w") }
            }
            else { $lines.Add('Storage levels healthy.') }
        }
        catch { $lines.Add("ERROR: $($_.Exception.Message)") }
        $lines.Add('')
    }

    if ($IncludeNetwork) {
        $lines.Add('--- NETWORK DIAGNOSTICS ---')
        try {
            $net = Get-NetworkDiagnostics
            $lines.Add("Adapters:")
            foreach ($a in $net.Adapters) {
                $lines.Add("  $($a.Name) | $($a.Status) | $($a.LinkSpeed) | $($a.MacAddress)")
            }
            $lines.Add("IP Addresses : $($net.IPAddresses -join ', ')")
            $lines.Add("Gateway      : $($net.DefaultGateway)")
            $lines.Add("DNS Servers  : $($net.DNSServers -join ', ')")
            $lines.Add('Tests:')
            foreach ($key in $net.Tests.Keys) {
                $t = $net.Tests[$key]
                $status = if ($t.Success) { 'OK' } else { 'FAIL' }
                $lines.Add("  $key -> $($t.Target) [$status] $($t.Detail)")
            }
            if ($net.Warnings.Count -gt 0) {
                $lines.Add('Warnings:')
                foreach ($w in $net.Warnings) { $lines.Add("  - $w") }
            }
        }
        catch { $lines.Add("ERROR: $($_.Exception.Message)") }
        $lines.Add('')
    }

    if ($IncludeHealth) {
        $lines.Add('--- SYSTEM HEALTH ---')
        try {
            $h = Get-HealthDiagnostics
            if ($h.Uptime) {
                $lines.Add("Uptime : $($h.Uptime.Display) (last boot $($h.Uptime.LastBoot))")
            }
            if ($h.Events.Count -gt 0) {
                $lines.Add("Recent critical/error events: $($h.Events.Count)")
                foreach ($e in $h.Events) {
                    $lines.Add("  [$($e.TimeCreated)] ID=$($e.Id) $($e.LevelDisplayName) $($e.ProviderName)")
                    $lines.Add("      $($e.ShortMessage)")
                }
            }
            elseif ($h.EventWarning) { $lines.Add($h.EventWarning) }
            if ($h.Battery) {
                $lines.Add("Battery : $($h.Battery.Name) - Status $($h.Battery.Status), Charge $($h.Battery.EstimatedCharge)%")
            }
            else { $lines.Add("Battery : $($h.BatteryNote)") }
            if ($h.Warnings.Count -gt 0) {
                $lines.Add('Warnings:')
                foreach ($w in $h.Warnings) { $lines.Add("  - $w") }
            }
        }
        catch { $lines.Add("ERROR: $($_.Exception.Message)") }
        $lines.Add('')
    }

    $lines.Add('=' * 60)
    $lines.Add('END OF REPORT')
    $lines.Add('=' * 60)
    return ($lines -join [Environment]::NewLine)
}

function Show-Menu {
    Clear-Host
    Write-Host '========================================' -ForegroundColor Cyan
    Write-Host '     WINDOWS PC DIAGNOSTICS TOOLKIT'     -ForegroundColor Cyan
    Write-Host '========================================' -ForegroundColor Cyan
    Write-Host '1. System Information'
    Write-Host '2. Storage Diagnostics'
    Write-Host '3. Network Diagnostics'
    Write-Host '4. System Health'
    Write-Host '5. Run All Diagnostics'
    Write-Host '6. Exit'
    Write-Host ''
    return Read-Host 'Select an option'
}

function Start-Toolkit {
    while ($true) {
        $choice = Show-Menu
        switch ($choice.Trim()) {
            '1' {
                Write-Host "`n===== SYSTEM INFORMATION =====" -ForegroundColor Cyan
                try {
                    $sys = Get-SystemInformation
                    if ($sys) { $sys | Format-List }
                    else { Write-Warning "Could not retrieve system information." }
                }
                catch { Write-Warning "Error: $($_.Exception.Message)" }
                Read-Host "`nPress ENTER to return to menu"
            }
            '2' {
                Write-Host "`n===== STORAGE DIAGNOSTICS =====" -ForegroundColor Cyan
                try {
                    $st = Get-StorageDiagnostics
                    if ($st.Drives.Count -gt 0) {
                        $st.Drives | Format-Table Drive, FileSystem, TotalGB, FreeGB, UsedGB, FreePercent, Status -AutoSize
                    }
                    if ($st.Warnings.Count -gt 0) {
                        foreach ($w in $st.Warnings) { Write-Warning $w }
                    }
                    else { Write-Host "Storage levels are healthy." -ForegroundColor Green }
                }
                catch { Write-Warning "Error: $($_.Exception.Message)" }
                Read-Host "`nPress ENTER to return to menu"
            }
            '3' {
                Write-Host "`n===== NETWORK DIAGNOSTICS =====" -ForegroundColor Cyan
                try {
                    $net = Get-NetworkDiagnostics
                    $net.Adapters | Format-Table Name, Status, LinkSpeed, MacAddress -AutoSize
                    Write-Host "IP Addresses : $($net.IPAddresses -join ', ')"
                    Write-Host "Gateway      : $($net.DefaultGateway)"
                    Write-Host "DNS Servers  : $($net.DNSServers -join ', ')"
                    Write-Host "`nConnectivity tests:"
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
                catch { Write-Warning "Error: $($_.Exception.Message)" }
                Read-Host "`nPress ENTER to return to menu"
            }
            '4' {
                Write-Host "`n===== SYSTEM HEALTH =====" -ForegroundColor Cyan
                try {
                    $h = Get-HealthDiagnostics
                    if ($h.Uptime) { Write-Host "Uptime : $($h.Uptime.Display) (last boot $($h.Uptime.LastBoot))" }
                    Write-Host "`nRecent events:"
                    if ($h.Events.Count -gt 0) {
                        $h.Events | Format-Table TimeCreated, Id, LevelDisplayName, ProviderName, ShortMessage -AutoSize -Wrap
                    }
                    elseif ($h.EventWarning) { Write-Host "  $($h.EventWarning)" -ForegroundColor Yellow }
                    else { Write-Host "  No recent critical/error events." -ForegroundColor Green }
                    Write-Host "`nBattery:"
                    if ($h.Battery) { $h.Battery | Format-List }
                    else { Write-Host "  $($h.BatteryNote)" -ForegroundColor DarkGray }
                    if ($h.Warnings.Count -gt 0) { foreach ($w in $h.Warnings) { Write-Warning $w } }
                }
                catch { Write-Warning "Error: $($_.Exception.Message)" }
                Read-Host "`nPress ENTER to return to menu"
            }
            '5' {
                Write-Host "`nRunning all diagnostics..." -ForegroundColor Cyan
                $body = Build-ReportBody -IncludeSystem -IncludeStorage -IncludeNetwork -IncludeHealth
                $stamp = Get-Date -Format 'yyyy-MM-dd_HHmmss'
                $file = Join-Path $reportsDir "Diagnostic_Report_$stamp.txt"
                Write-DiagnosticReport -Path $file -Content $body
                Write-Host "`nReport preview:" -ForegroundColor Cyan
                Write-Host $body
                Read-Host "`nPress ENTER to return to menu"
            }
            '6' {
                Write-Host "`nExiting. Stay healthy!" -ForegroundColor Cyan
                return
            }
            default {
                Write-Host "Invalid choice. Please select 1-6." -ForegroundColor Yellow
                Start-Sleep -Seconds 1
            }
        }
    }
}

Start-Toolkit