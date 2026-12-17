<#
.SYNOPSIS
    Collects basic computer and operating system information.
#>

function Get-SystemInformation {
    [CmdletBinding()]
    param()

    try {
        $computer        = Get-CimInstance -ClassName Win32_ComputerSystem -ErrorAction Stop
        $operatingSystem = Get-CimInstance -ClassName Win32_OperatingSystem -ErrorAction Stop
        $processor       = Get-CimInstance -ClassName Win32_Processor -ErrorAction Stop |
                           Select-Object -First 1
        $bios            = Get-CimInstance -ClassName Win32_BIOS -ErrorAction SilentlyContinue

        $lastBoot = $operatingSystem.LastBootUpTime
        $uptime   = (Get-Date) - $lastBoot

        [PSCustomObject]@{
            ComputerName      = $env:COMPUTERNAME
            Manufacturer      = $computer.Manufacturer
            Model             = $computer.Model
            OperatingSystem   = $operatingSystem.Caption
            WindowsVersion    = $operatingSystem.Version
            BuildNumber       = $operatingSystem.BuildNumber
            Architecture      = $operatingSystem.OSArchitecture
            Processor         = $processor.Name
            CPUCores          = $processor.NumberOfCores
            LogicalProcessors = $processor.NumberOfLogicalProcessors
            TotalRAMGB        = [math]::Round($computer.TotalPhysicalMemory / 1GB, 2)
            BIOSVersion       = if ($bios) { $bios.SMBIOSBIOSVersion } else { 'Unavailable' }
            LastBootTime      = $lastBoot
            UptimeDays        = [math]::Round($uptime.TotalDays, 2)
        }
    }
    catch {
        Write-Error "Failed to collect system information: $($_.Exception.Message)"
        return $null
    }
}

if ($MyInvocation.InvocationName -ne '.') {
    Write-Host "`n===== SYSTEM INFORMATION =====" -ForegroundColor Cyan
    $info = Get-SystemInformation
    if ($info) { $info | Format-List }
    else { Write-Warning "System information could not be retrieved." }
}