$ErrorActionPreference='Stop'
$root='C:\Users\'+[char]0xc720+[char]0xc7ac+[char]0xd559+'\Documents\Codex\Apps\AIStack'
# The opencodex shortcut also makes sure the shared local model server is ready.
& (Join-Path $PSScriptRoot 'start.ps1') -App opencodex -NoOpen
$bin=Join-Path $env:LOCALAPPDATA 'OpenAI\Codex\bin'
$cli=Get-ChildItem -LiteralPath $bin -Filter codex.exe -Recurse | Sort-Object LastWriteTime -Descending | Select-Object -First 1
if (-not $cli) {throw 'Codex CLI was not found.'}
Remove-Item Env:CODEX_HOME -ErrorAction SilentlyContinue
& $cli.FullName --oss --local-provider ollama --model qwen3:4b-instruct --sandbox workspace-write --cd (Join-Path $root 'projects')
