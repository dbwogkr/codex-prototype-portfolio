$ErrorActionPreference = 'Stop'
Set-Location -LiteralPath $PSScriptRoot
$runtimeNode = Join-Path $env:USERPROFILE '.cache\codex-runtimes\codex-primary-runtime\dependencies\node\bin\node.exe'
if (-not (Test-Path -LiteralPath $runtimeNode)) { $runtimeNode = (Get-Command node.exe -ErrorAction Stop).Source }
& $runtimeNode (Join-Path $PSScriptRoot 'scripts\backup.cjs')
if ($LASTEXITCODE -ne 0) { throw 'Database backup failed.' }
