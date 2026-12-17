# Methodology

## System information
Collected with `Get-CimInstance` against `Win32_ComputerSystem`,
`Win32_OperatingSystem`, `Win32_Processor` and `Win32_BIOS`. RAM is computed
from `TotalPhysicalMemory` and rounded to two decimals in GB.

## Storage usage
For every fixed logical drive (`Win32_LogicalDisk`, `DriveType=3`):
- used = size - free
- free% = (free / size) * 100
- Status is LOW SPACE when free% < 15 (configurable via -ThresholdPercent).
Drives with zero/unreadable size are skipped with a warning.

## Network
- Configuration via Get-NetAdapter (Up adapters) and Get-NetIPConfiguration.
- Connectivity via Test-Connection (gateway + 8.8.8.8) and Resolve-DnsName.
- Diagnosis maps combinations of gateway/external/DNS results to plain-English
  text. ICMP blocking is explicitly noted as a false-negative source.

## Health
- Uptime: (Get-Date) - Win32_OperatingSystem.LastBootUpTime.
- Events: Get-WinEvent with FilterHashtable (Level 1 & 2, System log, last 7
  days, max 10).
- Battery: Win32_Battery; desktops report "not available".

## Error handling
Every diagnostic function wraps its work in try/catch and collects failures
into a Warnings array. One failure never terminates the pipeline.