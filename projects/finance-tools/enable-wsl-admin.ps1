$ErrorActionPreference = 'Stop'
$logRoot = Join-Path $PSScriptRoot 'logs'
Start-Transcript -Path (Join-Path $logRoot 'windows-features.log') -Force
try {
    $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = New-Object Security.Principal.WindowsPrincipal($identity)
    if (!$principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
        throw 'Run this script as administrator to enable the Windows WSL features.'
    }
    & winget.exe install --id Microsoft.WSL --exact --source winget --silent --accept-source-agreements --accept-package-agreements --disable-interactivity
    if ($LASTEXITCODE -ne 0 -and !(Get-AppxPackage '*WindowsSubsystemForLinux*')) {
        throw 'WSL package installation failed. See windows-features.log for the installer result.'
    }
    $results = @()
    $results += Enable-WindowsOptionalFeature -Online -FeatureName VirtualMachinePlatform -All -NoRestart
    $results += Enable-WindowsOptionalFeature -Online -FeatureName Microsoft-Windows-Subsystem-Linux -All -NoRestart
    $results | Format-Table FeatureName,RestartNeeded
    'Windows features enabled. Restart Windows before starting Docker.' | Set-Content (Join-Path $logRoot 'wsl-features-status.txt')
} catch {
    $_.Exception.Message | Set-Content (Join-Path $logRoot 'wsl-features-status.txt')
    throw
} finally {
    Stop-Transcript
}
