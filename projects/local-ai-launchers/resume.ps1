$ErrorActionPreference='Stop'
& (Join-Path $PSScriptRoot 'start.ps1') -App LibreChat
Write-Host 'LibreChat started. Create your local LibreChat account in the browser.'
$root='C:\Users\'+[char]0xc720+[char]0xc7ac+[char]0xd559+'\Documents\Codex\Apps\AIStack'
$envFile=Join-Path $root 'repos\OpenBot\.env'
if ((Get-Content -LiteralPath $envFile -Raw) -match '(?m)^INTELLIGENCE_API_KEY=.+$') {
    & (Join-Path $PSScriptRoot 'start.ps1') -App OpenBot
} else {
    Write-Host 'OpenBot: first run OpenBot-Connect.cmd and finish your free account connection.'
}
Read-Host 'Press Enter to close'
