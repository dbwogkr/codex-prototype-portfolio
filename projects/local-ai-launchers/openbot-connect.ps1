$ErrorActionPreference='Stop'
$root='C:\Users\'+[char]0xc720+[char]0xc7ac+[char]0xd559+'\Documents\Codex\Apps\AIStack'
$node=Join-Path $root 'runtimes\node\node-v24.21.0-win-x64'
$bun=Join-Path $root 'runtimes\bun\bun-windows-x64'
$env:PATH="C:\Users\Public\Documents\Codex-AI-Runtime;$node;$bun;$env:PATH"
Set-Location (Join-Path $root 'repos\OpenBot')
Write-Host 'OpenBot requires a free CopilotKit account. Sign in yourself in the browser that opens.'
& (Join-Path $node 'npx.cmd') --yes copilotkit@latest login
if ($LASTEXITCODE -ne 0) {throw 'CopilotKit login did not complete.'}
& (Join-Path $node 'npx.cmd') --yes copilotkit@latest project select
if ($LASTEXITCODE -ne 0) {throw 'CopilotKit project selection did not complete.'}
& (Join-Path $bun 'bun.exe') scripts/setup-learning.ts
if ($LASTEXITCODE -ne 0) {throw 'OpenBot project setup did not complete.'}
Write-Host 'Connection saved. After Windows restart, open OpenBot.cmd.'
Read-Host 'Press Enter to close'
