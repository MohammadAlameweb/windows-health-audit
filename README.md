# Automated Windows System & Network Health Audit (PowerShell)

A lightweight, read-only PowerShell diagnostic script that collects key Windows workstation health and network metrics and exports a clean, client-ready HTML report in seconds.

## What It Audits
- **System & OS:** Windows version, build number, and system uptime
- **Performance:** Current CPU load and RAM utilization (free vs. total GB)
- **Storage:** All local disk volumes with total size, free space, and free percentage
- **Network & DNS:** Gateway/internet ping latency (`1.1.1.1`) and DNS resolution check (`cloudflare.com`)
- **Process Footprint:** Top 5 memory-consuming processes with PIDs and RAM usage

## Safety
100% read-only—makes zero modifications to Windows Registry, services, firewall rules, or system files.

## Quick Start (Windows PowerShell)

```powershell
powershell -ExecutionPolicy Bypass -File .\windows_health_audit.ps1 -OutputPath ".\SystemHealthReport.html"
```

Open `SystemHealthReport.html` in any browser to view or share the diagnostic report.