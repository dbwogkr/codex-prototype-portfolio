$ErrorActionPreference = 'Stop'
Set-Location -LiteralPath $PSScriptRoot
if (-not (Test-Path -LiteralPath 'logs\public-access.json')) { Write-Host 'No public access record.'; exit 0 }
$state = Get-Content -LiteralPath 'logs\public-access.json' -Raw | ConvertFrom-Json
$expected = @{
    supervisor = (Join-Path $PSScriptRoot 'scripts\public-access.cjs')
    server = (Join-Path $PSScriptRoot 'node_modules\next\dist\bin\next')
    tunnel = (Join-Path $PSScriptRoot '.runtime\cloudflared.exe')
}
# Verify all process identities before stopping any of them; the database stays intact.
$verified = @()
foreach ($record in $state.processes) {
    $processInfo = Get-CimInstance Win32_Process -Filter "ProcessId = $($record.pid)" -ErrorAction SilentlyContinue
    if (-not $processInfo) { continue }
    $timeDifference = [Math]::Abs(($processInfo.CreationDate.ToUniversalTime() - ([DateTime]$record.startedAt).ToUniversalTime()).TotalSeconds)
    $owned = $expected.ContainsKey($record.kind) -and $processInfo.CommandLine.Contains($expected[$record.kind]) -and $processInfo.ExecutablePath -eq $record.executable -and $timeDifference -lt 15
    if ($record.kind -eq 'server') { $owned = $owned -and $processInfo.CommandLine.Contains('--port 3212') }
    if ($record.kind -eq 'tunnel') { $owned = $owned -and $processInfo.CommandLine.Contains('http://127.0.0.1:3212') }
    if (-not $owned) { throw 'Public process identity changed. No process was stopped.' }
    $verified += $processInfo.ProcessId
}
foreach ($processId in $verified) { Stop-Process -Id $processId -ErrorAction SilentlyContinue }
$state.status = 'stopped'
$state | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath 'logs\public-access.json' -Encoding UTF8
Write-Host 'Public access stopped. data/remote.db preserved.'
