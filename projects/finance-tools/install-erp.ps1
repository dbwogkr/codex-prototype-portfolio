$ErrorActionPreference = 'Stop'
Write-Host 'Installing WSL and Docker Desktop. Windows may show an administrator prompt.'
& winget.exe install --id Microsoft.WSL --exact --source winget --accept-source-agreements --accept-package-agreements
$featureScript = Join-Path $PSScriptRoot 'enable-wsl-admin.ps1'
$identity = [Security.Principal.WindowsIdentity]::GetCurrent()
$principal = New-Object Security.Principal.WindowsPrincipal($identity)
if ($principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    & $featureScript
} else {
    Start-Process powershell.exe -Verb RunAs -WindowStyle Hidden -Wait -ArgumentList @('-NoProfile','-ExecutionPolicy','Bypass','-File',('"' + $featureScript + '"'))
}
$dockerInstalled = (Test-Path 'C:\Program Files\Docker\Docker\resources\bin\docker.exe') -or (Test-Path (Join-Path $env:LOCALAPPDATA 'Programs\DockerDesktop\resources\bin\docker.exe'))
if (!$dockerInstalled) {
    & winget.exe install --id Docker.DockerDesktop --exact --source winget --override 'install --user --accept-license --backend=wsl-2 --no-windows-containers' --accept-source-agreements --accept-package-agreements
    if ($LASTEXITCODE -ne 0) { throw 'Docker install did not finish. Follow the installer message and retry after reboot.' }
}
Write-Host 'Restart Windows if requested. Then open Docker Desktop and finish its first-run setup. Run START.cmd, option 5.'
