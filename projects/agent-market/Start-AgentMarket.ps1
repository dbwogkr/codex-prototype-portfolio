param([switch]$NoBrowser)
$ErrorActionPreference = 'Stop'
Set-Location -LiteralPath $PSScriptRoot
$runtimeNode = Join-Path $env:USERPROFILE '.cache\codex-runtimes\codex-primary-runtime\dependencies\node\bin\node.exe'
if (-not (Test-Path -LiteralPath $runtimeNode)) { $runtimeNode = (Get-Command node.exe -ErrorAction Stop).Source }
$env:PATH = (Split-Path -Parent $runtimeNode) + ';' + $env:PATH
$env:NEXT_TELEMETRY_DISABLED = '1'
$url = 'http://127.0.0.1:3210'
try {
    $health = Invoke-RestMethod -Uri "$url/api/health" -TimeoutSec 3
    if ($health.service -eq 'agent-market') {
        if (-not $NoBrowser) { Start-Process $url }
        Write-Host "Agent Market is ready: $url"
        exit 0
    }
} catch { }
if (Get-NetTCPConnection -LocalPort 3210 -State Listen -ErrorAction SilentlyContinue) {
    throw 'Port 3210 is already in use by another service. No process was stopped.'
}
if (-not (Test-Path -LiteralPath '.env')) { Copy-Item -LiteralPath '.env.example' -Destination '.env' }
if (-not (Test-Path -LiteralPath 'node_modules\next')) {
    & npm.cmd ci --ignore-scripts
    if ($LASTEXITCODE -ne 0) { throw 'Dependency installation failed.' }
}
& $runtimeNode scripts/prepare-db.cjs
if ($LASTEXITCODE -ne 0) { throw 'Database preparation failed.' }
$generatedSchema = 'node_modules\.prisma\client\schema.prisma'
$clientReady = (Test-Path -LiteralPath $generatedSchema) -and (Test-Path -LiteralPath 'node_modules\.prisma\client\index.js')
# Prisma formats its generated schema, so file hashes are not comparable.
# Schema edits require the explicit db:generate step with both servers stopped.
if (-not $clientReady) {
    & $runtimeNode node_modules/prisma/build/index.js generate
    if ($LASTEXITCODE -ne 0) { throw 'Prisma client generation failed. Stop both app servers before regenerating after a schema change.' }
}
& $runtimeNode node_modules/prisma/build/index.js migrate deploy
if ($LASTEXITCODE -ne 0) { throw 'Database migration failed.' }
if ((Get-Content -LiteralPath '.env' -Raw) -match 'DEMO_MODE\s*=\s*"?true') {
    & $runtimeNode --import tsx prisma/seed.ts
    if ($LASTEXITCODE -ne 0) { throw 'Demo seed failed.' }
}
if (-not (Test-Path -LiteralPath '.next\BUILD_ID')) {
    & $runtimeNode node_modules/next/dist/bin/next build --webpack
    if ($LASTEXITCODE -ne 0) { throw 'Production build failed.' }
}
New-Item -ItemType Directory -Force -Path 'logs' | Out-Null
$nextCli = Join-Path $PSScriptRoot 'node_modules\next\dist\bin\next'
$serverProcess = Start-Process -FilePath $runtimeNode -ArgumentList @("`"$nextCli`"", 'start', '--hostname', '127.0.0.1', '--port', '3210') -WorkingDirectory $PSScriptRoot -WindowStyle Hidden -PassThru -RedirectStandardOutput (Join-Path $PSScriptRoot 'logs\server.log') -RedirectStandardError (Join-Path $PSScriptRoot 'logs\server-error.log')
@{ pid = $serverProcess.Id; startedAt = $serverProcess.StartTime.ToUniversalTime().ToString('o'); executable = $runtimeNode; nextCli = $nextCli } | ConvertTo-Json | Set-Content -LiteralPath 'logs\server-process.json' -Encoding UTF8
for ($attempt = 0; $attempt -lt 40; $attempt++) {
    Start-Sleep -Milliseconds 500
    try {
        $health = Invoke-RestMethod -Uri "$url/api/health" -TimeoutSec 2
        if ($health.service -eq 'agent-market') {
            if (-not $NoBrowser) { Start-Process $url }
            Write-Host "Agent Market is ready: $url"
            exit 0
        }
    } catch { }
    if ($serverProcess.HasExited) { break }
}
throw 'Server did not become ready. Check logs/server-error.log.'
