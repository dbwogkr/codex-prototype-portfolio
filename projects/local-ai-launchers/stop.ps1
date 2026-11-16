$ErrorActionPreference='Continue'
$root='C:\Users\'+[char]0xc720+[char]0xc7ac+[char]0xd559+'\Documents\Codex\Apps\AIStack'
foreach ($app in @('moneyprinter','voxcpm','openhands','opencodex')) {
    $pidFile=Join-Path $root "state\$app.pid"
    if (-not (Test-Path -LiteralPath $pidFile)) {continue}
    $ownedPid=[int](Get-Content -LiteralPath $pidFile)
    $p=Get-CimInstance Win32_Process -Filter "ProcessId=$ownedPid"
    if ($p -and ($p.CommandLine -like '*AIStack*' -or $p.CommandLine -like '*AI-Programs*voxcpm_cpu.py*')) {
        & taskkill.exe /PID $ownedPid /T /F
    }
}
$node=Join-Path $root 'runtimes\node\node-v24.21.0-win-x64\node.exe'
$cli=Join-Path $root 'packages\node_modules\hyperframes\bin\hyperframes.mjs'
& $node $cli preview (Join-Path $root 'hyperframes-demo') --stop
Write-Host 'App web servers stopped. Open their shortcuts to start again.'
