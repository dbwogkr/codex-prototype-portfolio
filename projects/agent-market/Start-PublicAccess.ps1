param([switch]$NoBrowser)
$ErrorActionPreference = 'Stop'
Set-Location -LiteralPath $PSScriptRoot
$stateFile = Join-Path $PSScriptRoot 'logs\public-access.json'
if (Test-Path -LiteralPath $stateFile) {
    $state = Get-Content -LiteralPath $stateFile -Raw | ConvertFrom-Json
    $supervisor = $state.processes | Where-Object kind -eq 'supervisor'
    $running = Get-CimInstance Win32_Process -Filter "ProcessId = $($supervisor.pid)" -ErrorAction SilentlyContinue
    if ($running -and $running.CommandLine.Contains((Join-Path $PSScriptRoot 'scripts\public-access.cjs'))) {
        if ($state.status -eq 'ready') {
            Write-Host "Agent Market: $($state.url)"
            if (-not $NoBrowser) { Start-Process $state.url }
            exit 0
        }
        throw 'Public access is already starting. Check logs/public-access.json.'
    }
}
$runtimeNode = Join-Path $env:USERPROFILE '.cache\codex-runtimes\codex-primary-runtime\dependencies\node\bin\node.exe'
if (-not (Test-Path -LiteralPath $runtimeNode)) { $runtimeNode = (Get-Command node.exe -ErrorAction Stop).Source }
New-Item -ItemType Directory -Force -Path 'logs' | Out-Null
$scriptPath = Join-Path $PSScriptRoot 'scripts\public-access.cjs'
$launcher = Start-Process -FilePath $runtimeNode -ArgumentList @("`"$scriptPath`"") -WorkingDirectory $PSScriptRoot -WindowStyle Hidden -PassThru -RedirectStandardOutput (Join-Path $PSScriptRoot 'logs\public-launch.log') -RedirectStandardError (Join-Path $PSScriptRoot 'logs\public-error.log')
for ($attempt = 0; $attempt -lt 120; $attempt++) {
    Start-Sleep -Seconds 1
    if (Test-Path -LiteralPath $stateFile) {
        try { $state = Get-Content -LiteralPath $stateFile -Raw | ConvertFrom-Json } catch { continue }
        if ($state.status -eq 'ready' -and ($state.processes | Where-Object kind -eq 'supervisor').pid -eq $launcher.Id) {
            Write-Host "Agent Market: $($state.url)"
            Write-Host 'Use the same URL and account on your computer and phone. Keep this PC awake.'
            if (-not $NoBrowser) { Start-Process $state.url }
            exit 0
        }
    }
    $launcher.Refresh()
    if ($launcher.HasExited) { throw 'Public access stopped. Check logs/public-error.log and logs/public-tunnel.log.' }
}
throw 'Public access has not become ready. Check the public log files.'
