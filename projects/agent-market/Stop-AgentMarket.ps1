$ErrorActionPreference = 'Stop'
Set-Location -LiteralPath $PSScriptRoot
if (-not (Test-Path -LiteralPath 'logs\server-process.json')) { Write-Host 'No managed server record found.'; exit 0 }
$record = Get-Content -LiteralPath 'logs\server-process.json' -Raw | ConvertFrom-Json
$serverProcess = Get-Process -Id $record.pid -ErrorAction SilentlyContinue
if (-not $serverProcess) { Write-Host 'Agent Market is already stopped.'; exit 0 }
$nextCli = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot 'node_modules\next\dist\bin\next'))
$info = Get-CimInstance Win32_Process -Filter "ProcessId = $($serverProcess.Id)"
$sameStart = $serverProcess.StartTime.ToUniversalTime() -eq ([DateTime]$record.startedAt).ToUniversalTime()
if (-not $sameStart -or $info.ExecutablePath -ne $record.executable -or $record.nextCli -ne $nextCli -or -not $info.CommandLine.Contains($nextCli)) {
    throw 'The saved process identity does not match this application. No process was stopped.'
}
Stop-Process -Id $serverProcess.Id
Write-Host 'Agent Market stopped. Database preserved.'
