<#
.SYNOPSIS
    Automated Windows System & Network Health Diagnostic Script
.DESCRIPTION
    Collects key Windows workstation health metrics (OS uptime, CPU/RAM load,
    disk free space, network adapter status, DNS & gateway latency, and top
    memory-consuming processes) and exports a clean HTML audit report.
    Read-only: makes zero changes to system configuration.
.EXAMPLE
    .\windows_health_audit.ps1 -OutputPath ".\SystemHealthReport.html"
#>

param(
    [string]$OutputPath = ".\SystemHealthReport.html",
    [string]$DnsTestHost = "cloudflare.com",
    [string]$PingTarget = "1.1.1.1"
)

$ErrorActionPreference = "SilentlyContinue"
$Timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"

# 1. OS & Uptime
$OS = Get-CimInstance Win32_OperatingSystem
$Uptime = (Get-Date) - $OS.LastBootUpTime
$UptimeFormatted = "{0}d {1}h {2}m" -f $Uptime.Days, $Uptime.Hours, $Uptime.Minutes

# 2. CPU & Memory
$CpuLoad = (Get-CimInstance Win32_Processor | Measure-Object -Property LoadPercentage -Average).Average
$TotalRamGB = [math]::Round($OS.TotalVisibleMemorySize / 1MB, 2)
$FreeRamGB  = [math]::Round($OS.FreePhysicalMemory / 1MB, 2)
$UsedRamPct = [math]::Round((($TotalRamGB - $FreeRamGB) / $TotalRamGB) * 100, 1)

# 3. Disk Space
$Disks = Get-CimInstance Win32_LogicalDisk -Filter "DriveType=3" | Select-Object `
    DeviceID,
    @{Name="SizeGB"; Expression={[math]::Round($_.Size / 1GB, 1)}},
    @{Name="FreeGB"; Expression={[math]::Round($_.FreeSpace / 1GB, 1)}},
    @{Name="FreePct"; Expression={[math]::Round(($_.FreeSpace / $_.Size) * 100, 1)}}

# 4. Network & DNS Diagnostics
$PingResult = Test-Connection -ComputerName $PingTarget -Count 3
$AvgLatencyMs = if ($PingResult) { [math]::Round(($PingResult | Measure-Object ResponseTime -Average).Average, 1) } else { "Failed" }
$DnsResult = Resolve-DnsName -Name $DnsTestHost -Type A | Select-Object -First 1
$DnsStatus = if ($DnsResult) { "OK ($($DnsResult.IPAddress))" } else { "Failed" }

# 5. Top 5 Memory Processes
$TopProcs = Get-Process | Sort-Object WorkingSet64 -Descending | Select-Object -First 5 `
    Name, Id, @{Name="MemoryMB"; Expression={[math]::Round($_.WorkingSet64 / 1MB, 1)}}

# Build HTML Report
$DiskRows = ($Disks | ForEach-Object {
    "<tr><td>$($_.DeviceID)</td><td>$($_.SizeGB) GB</td><td>$($_.FreeGB) GB</td><td>$($_.FreePct)%</td></tr>"
}) -join "`n"

$ProcRows = ($TopProcs | ForEach-Object {
    "<tr><td>$($_.Name)</td><td>$($_.Id)</td><td>$($_.MemoryMB) MB</td></tr>"
}) -join "`n"

$Html = @"
<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="UTF-8">
<title>Windows Health Audit - $env:COMPUTERNAME</title>
<style>
  body { font-family: Segoe UI, Arial, sans-serif; margin: 32px; color: #1f2937; background: #f8fafc; }
  .card { background: #ffffff; border: 1px solid #e2e8f0; border-radius: 10px; padding: 20px; margin-bottom: 18px; }
  h1 { margin-top: 0; color: #0f172a; }
  table { width: 100%; border-collapse: collapse; margin-top: 10px; }
  th, td { text-align: left; padding: 8px 12px; border-bottom: 1px solid #e2e8f0; }
  th { background: #f1f5f9; }
</style>
</head>
<body>
  <h1>Windows System & Network Health Report</h1>
  <p><strong>Host:</strong> $env:COMPUTERNAME &nbsp;|&nbsp; <strong>Generated:</strong> $Timestamp</p>

  <div class="card">
    <h2>System Summary</h2>
    <table>
      <tr><th>Metric</th><th>Value</th></tr>
      <tr><td>Operating System</td><td>$($OS.Caption) ($($OS.Version))</td></tr>
      <tr><td>System Uptime</td><td>$UptimeFormatted</td></tr>
      <tr><td>CPU Load</td><td>$CpuLoad%</td></tr>
      <tr><td>RAM Usage</td><td>$UsedRamPct% ($FreeRamGB GB free of $TotalRamGB GB)</td></tr>
      <tr><td>Ping ($PingTarget)</td><td>$AvgLatencyMs ms</td></tr>
      <tr><td>DNS Resolution ($DnsTestHost)</td><td>$DnsStatus</td></tr>
    </table>
  </div>

  <div class="card">
    <h2>Disk Volumes</h2>
    <table>
      <tr><th>Drive</th><th>Total</th><th>Free</th><th>Free %</th></tr>
      $DiskRows
    </table>
  </div>

  <div class="card">
    <h2>Top 5 Memory-Consuming Processes</h2>
    <table>
      <tr><th>Process</th><th>PID</th><th>RAM</th></tr>
      $ProcRows
    </table>
  </div>
</body>
</html>
"@

$Html | Out-File -FilePath $OutputPath -Encoding UTF8
Write-Host "Health report exported to $OutputPath" -ForegroundColor Green
