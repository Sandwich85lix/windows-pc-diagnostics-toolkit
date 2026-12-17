# Windows PC Diagnostics & Troubleshooting Toolkit

A PowerShell-based diagnostics toolkit that collects system information and
performs storage, network and health checks, then writes a timestamped report.

## Problem

Technicians repeatedly run the same commands to answer the same support
questions. This toolkit bundles those checks into one menu-driven application.

## Features

- **System information** — hostname, OS, CPU, RAM, uptime
- **Storage diagnostics** — per-drive capacity, free %, low-space warnings
- **Network diagnostics** — adapters, IP, gateway, DNS, ping/DNS tests
- **Health diagnostics** — uptime, recent critical/error System events, battery
- **Report generation** — timestamped text reports in `reports/`
- **Robust error handling** — failures do not crash the app

## Technologies

- Windows PowerShell 5.1 / PowerShell 7+
- WMI / CIM (`Get-CimInstance`)
- NetTCPIP (`Get-NetIPConfiguration`, `Get-NetAdapter`, `Test-Connection`)
- `Resolve-DnsName`, `Get-WinEvent`
- Git + GitHub

## Installation

```powershell
git clone https://github.com/YOUR_USERNAME/windows-pc-diagnostics-toolkit.git
cd windows-pc-diagnostics-toolkit

## Screenshots

### Main menu
![Main menu](screenshots/menu.png)

### System information
![System information](screenshots/system-info.png)

### Storage diagnostics
![Storage diagnostics](screenshots/storage-check.png)

### Network diagnostics
![Network diagnostics](screenshots/network-check.png)