$ErrorActionPreference = 'Stop'
$taskSource = Join-Path $PSScriptRoot 'UsageWidget.cs'
$taskOutput = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..\..\windows'))
New-Item -ItemType Directory -Path $taskOutput -Force | Out-Null
$taskFramework = Join-Path $env:WINDIR 'Microsoft.NET\Framework64\v4.0.30319'
$taskCompiler = Join-Path $taskFramework 'csc.exe'
$taskReferences = @('System.dll', 'System.Core.dll', 'System.Web.Extensions.dll', 'System.Drawing.dll', 'System.Windows.Forms.dll', 'WPF\WindowsBase.dll', 'WPF\PresentationCore.dll', 'WPF\PresentationFramework.dll', 'System.Xaml.dll')
$taskArgs = @('/nologo', '/target:winexe', '/optimize+', '/utf8output', ('/out:' + (Join-Path $taskOutput 'UsageWidget.exe')))
foreach ($taskReference in $taskReferences) { $taskArgs += '/reference:' + (Join-Path $taskFramework $taskReference) }
& $taskCompiler @taskArgs $taskSource
if ($LASTEXITCODE -ne 0) { throw 'Windows build failed' }
Write-Output 'Windows widget built.'
