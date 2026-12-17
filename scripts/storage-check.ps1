<#
.SYNOPSIS
    Reports storage usage for all fixed logical drives.
#>

function Get-StorageDiagnostics {
    [CmdletBinding()]
    param([double]$ThresholdPercent = 15)

    $results  = @()
    $warnings = @()

    try {
        $drives = Get-CimInstance -ClassName Win32_LogicalDisk -Filter "DriveType=3" -ErrorAction Stop

        if (-not $drives) {
            return [PSCustomObject]@{
                Drives   = @()
                Warnings = @("No fixed drives found.")
            }
        }

        foreach ($drive in $drives) {
            if (-not $drive.Size -or $drive.Size -eq 0) {
                $warnings += "Drive $($drive.DeviceID) has no readable size (may be unready)."
                continue
            }

            $totalBytes = [double]$drive.Size
            $freeBytes  = [double]$drive.FreeSpace
            $usedBytes  = $totalBytes - $freeBytes
            $freePct    = [math]::Round(($freeBytes / $totalBytes) * 100, 2)
            $usedPct    = [math]::Round(($usedBytes / $totalBytes) * 100, 2)

            $status = if ($freePct -lt $ThresholdPercent) { 'LOW SPACE' } else { 'Healthy' }

            $results += [PSCustomObject]@{
                Drive       = $drive.DeviceID
                VolumeLabel = $drive.VolumeName
                FileSystem  = $drive.FileSystem
                TotalGB     = [math]::Round($totalBytes / 1GB, 2)
                FreeGB      = [math]::Round($freeBytes  / 1GB, 2)
                UsedGB      = [math]::Round($usedBytes  / 1GB, 2)
                FreePercent = $freePct
                UsedPercent = $usedPct
                Status      = $status
            }

            if ($freePct -lt $ThresholdPercent) {
                $warnings += "Drive $($drive.DeviceID) has only $freePct% free."
            }
        }
    }
    catch {
        Write-Error "Storage check failed: $($_.Exception.Message)"
        $warnings += "Storage check error: $($_.Exception.Message)"
    }

    return [PSCustomObject]@{
        Drives   = $results
        Warnings = $warnings
    }
}

if ($MyInvocation.InvocationName -ne '.') {
    Write-Host "`n===== STORAGE DIAGNOSTICS =====" -ForegroundColor Cyan
    $data = Get-StorageDiagnostics
    if ($data.Drives.Count -gt 0) {
        $data.Drives | Format-Table Drive, FileSystem, TotalGB, FreeGB, UsedGB, FreePercent, Status -AutoSize
    }
    if ($data.Warnings.Count -gt 0) {
        foreach ($w in $data.Warnings) { Write-Warning $w }
    }
    else { Write-Host "Storage levels are healthy." -ForegroundColor Green }
}