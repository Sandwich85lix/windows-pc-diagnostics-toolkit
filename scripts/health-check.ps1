<#
.SYNOPSIS
    Checks uptime, recent critical System events and battery info.
#>

function Get-HealthDiagnostics {
    [CmdletBinding()]
    param(
        [int]$EventMaxCount      = 10,
        [int]$EventLookbackDays  = 7
    )

    $health = [PSCustomObject]@{
        Uptime       = $null
        Events       = @()
        EventWarning = $null
        Battery      = $null
        BatteryNote  = $null
        Warnings     = @()
    }

    try {
        $os = Get-CimInstance Win32_OperatingSystem -ErrorAction Stop
        $lastBoot = $os.LastBootUpTime
        $uptime = (Get-Date) - $lastBoot
        $health.Uptime = [PSCustomObject]@{
            LastBoot = $lastBoot
            Days     = [math]::Round($uptime.TotalDays, 2)
            Hours    = [math]::Round($uptime.TotalHours, 2)
            Display  = "{0}d {1}h {2}m" -f $uptime.Days, $uptime.Hours, $uptime.Minutes
        }
        if ($uptime.TotalDays -gt 30) {
            $health.Warnings += "System has been running $([math]::Round($uptime.TotalDays,1)) days - consider a restart."
        }
    }
    catch { $health.Warnings += "Uptime retrieval failed: $($_.Exception.Message)" }

    try {
        $events = Get-WinEvent -FilterHashtable @{
            LogName   = 'System'
            Level     = 1,2
            StartTime = (Get-Date).AddDays(-$EventLookbackDays)
        } -MaxEvents $EventMaxCount -ErrorAction Stop

        $health.Events = $events | Select-Object @{
            Name = 'TimeCreated'; Expression = { $_.TimeCreated }
        }, @{
            Name = 'Id'; Expression = { $_.Id }
        }, @{
            Name = 'LevelDisplayName'; Expression = { $_.LevelDisplayName }
        }, @{
            Name = 'ProviderName'; Expression = { $_.ProviderName }
        }, @{
            Name = 'ShortMessage'; Expression = {
                $m = ($_.Message -replace '\s+', ' ')
                if ($m.Length -gt 120) { $m.Substring(0,120) } else { $m }
            }
        }
    }
    catch {
        if ($_.Exception.Message -match 'No events were found') {
            $health.EventWarning = "No critical/error System events found in the last $EventLookbackDays days."
        }
        else {
            $health.EventWarning = "Could not read System event log: $($_.Exception.Message)"
            $health.Warnings += $health.EventWarning
        }
    }

    try {
        $battery = Get-CimInstance Win32_Battery -ErrorAction Stop | Select-Object -First 1
        if ($battery) {
            $health.Battery = [PSCustomObject]@{
                Name            = $battery.Name
                Status          = $battery.BatteryStatus
                EstimatedCharge = $battery.EstimatedChargeRemaining
            }
        }
        else { $health.BatteryNote = 'No battery detected (desktop or unsupported hardware).' }
    }
    catch { $health.BatteryNote = 'Battery information unavailable on this device.' }

    return $health
}

if ($MyInvocation.InvocationName -ne '.') {
    Write-Host "`n===== SYSTEM HEALTH =====" -ForegroundColor Cyan
    $h = Get-HealthDiagnostics
    if ($h.Uptime) {
        Write-Host "Last boot : $($h.Uptime.LastBoot)"
        Write-Host "Running   : $($h.Uptime.Display)"
    }
    if ($h.Events.Count -gt 0) {
        $h.Events | Format-Table TimeCreated, Id, LevelDisplayName, ProviderName, ShortMessage -AutoSize -Wrap
    }
    elseif ($h.EventWarning) { Write-Host "  $($h.EventWarning)" -ForegroundColor Yellow }
    else { Write-Host "  No recent critical/error events." -ForegroundColor Green }
    if ($h.Battery) { $h.Battery | Format-List }
    else { Write-Host "  $($h.BatteryNote)" -ForegroundColor DarkGray }
    if ($h.Warnings.Count -gt 0) { foreach ($w in $h.Warnings) { Write-Warning $w } }
}