param([string]$SdkRoot, [string]$JavaHome, [string]$OutputDirectory, [string]$BuildRoot = 'C:\Users\Public\Documents\ESTsoft\CreatorTemp\QuotaWidgetBuild')
$ErrorActionPreference = 'Stop'
$taskWorkspace = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..\..\..\..'))
if (!$SdkRoot) { $SdkRoot = Join-Path $taskWorkspace 'work\android-sdk' }
if (!$JavaHome) { $JavaHome = $env:JAVA_HOME }
if (!$JavaHome) { $JavaHome = Split-Path (Split-Path (Get-Command javac).Source) }
if (!$OutputDirectory) { $OutputDirectory = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..\..\android')) }
$taskBuild = $BuildRoot
$taskTools = (Get-ChildItem -LiteralPath (Join-Path $SdkRoot 'tools') -Directory | Select-Object -First 1).FullName
$taskPlatform = (Get-ChildItem -LiteralPath (Join-Path $SdkRoot 'platform') -Directory | Select-Object -First 1).FullName
$taskAndroidJar = Join-Path $taskBuild 'android.jar'
foreach ($taskDir in @($taskBuild, $OutputDirectory, (Join-Path $taskBuild 'gen'), (Join-Path $taskBuild 'classes'), (Join-Path $taskBuild 'dex'))) { New-Item -ItemType Directory -Path $taskDir -Force | Out-Null }
Copy-Item -LiteralPath (Join-Path $taskPlatform 'android.jar') -Destination $taskAndroidJar -Force
$taskStage = Join-Path $taskBuild 'source'
New-Item -ItemType Directory -Path $taskStage -Force | Out-Null
Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'res'), (Join-Path $PSScriptRoot 'java'), (Join-Path $PSScriptRoot 'AndroidManifest.xml') -Destination $taskStage -Force -Recurse
function Invoke-Checked([string]$taskBinary, [string[]]$taskArguments) { & $taskBinary @taskArguments; if ($LASTEXITCODE -ne 0) { throw ('Build failed: ' + [IO.Path]::GetFileName($taskBinary)) } }
$taskAapt = Join-Path $taskTools 'aapt2.exe'
Invoke-Checked $taskAapt @('compile', '--dir', (Join-Path $taskStage 'res'), '-o', (Join-Path $taskBuild 'compiled.zip'))
Invoke-Checked $taskAapt @('link', '-o', (Join-Path $taskBuild 'resources.apk'), '--manifest', (Join-Path $taskStage 'AndroidManifest.xml'), '-I', $taskAndroidJar, '--java', (Join-Path $taskBuild 'gen'), '--min-sdk-version', '26', '--target-sdk-version', '35', (Join-Path $taskBuild 'compiled.zip'))
$taskSources = @((Get-ChildItem -LiteralPath (Join-Path $taskStage 'java') -Filter '*.java' -Recurse).FullName) + @((Get-ChildItem -LiteralPath (Join-Path $taskBuild 'gen') -Filter '*.java' -Recurse).FullName)
Invoke-Checked (Join-Path $JavaHome 'bin\javac.exe') (@('-encoding', 'UTF-8', '-source', '8', '-target', '8', '-classpath', $taskAndroidJar, '-d', (Join-Path $taskBuild 'classes')) + $taskSources)
Invoke-Checked (Join-Path $JavaHome 'bin\jar.exe') @('cf', (Join-Path $taskBuild 'classes.jar'), '-C', (Join-Path $taskBuild 'classes'), '.')
Invoke-Checked (Join-Path $JavaHome 'bin\java.exe') @('-cp', (Join-Path $taskTools 'lib\d8.jar'), 'com.android.tools.r8.D8', '--lib', $taskAndroidJar, '--min-api', '26', '--output', (Join-Path $taskBuild 'dex'), (Join-Path $taskBuild 'classes.jar'))
Copy-Item -LiteralPath (Join-Path $taskBuild 'resources.apk') -Destination (Join-Path $taskBuild 'unsigned.apk') -Force
Add-Type -AssemblyName System.IO.Compression
$taskZip = [IO.Compression.ZipFile]::Open((Join-Path $taskBuild 'unsigned.apk'), [IO.Compression.ZipArchiveMode]::Update)
try { foreach ($taskDex in Get-ChildItem -LiteralPath (Join-Path $taskBuild 'dex') -Filter '*.dex') { [IO.Compression.ZipFileExtensions]::CreateEntryFromFile($taskZip, $taskDex.FullName, $taskDex.Name, [IO.Compression.CompressionLevel]::NoCompression) | Out-Null } } finally { $taskZip.Dispose() }
Invoke-Checked (Join-Path $taskTools 'zipalign.exe') @('-f', '4', (Join-Path $taskBuild 'unsigned.apk'), (Join-Path $taskBuild 'aligned.apk'))
$taskKey = Join-Path $taskBuild 'quota-debug.p12'
if (!(Test-Path -LiteralPath $taskKey)) { Invoke-Checked (Join-Path $JavaHome 'bin\keytool.exe') @('-genkeypair', '-keystore', $taskKey, '-storepass', 'android', '-keypass', 'android', '-alias', 'quota-debug', '-keyalg', 'RSA', '-keysize', '2048', '-validity', '10000', '-dname', 'CN=Quota Local Development') }
Invoke-Checked (Join-Path $JavaHome 'bin\java.exe') @('-jar', (Join-Path $taskTools 'lib\apksigner.jar'), 'sign', '--ks', $taskKey, '--ks-pass', 'pass:android', '--key-pass', 'pass:android', '--ks-key-alias', 'quota-debug', '--out', (Join-Path $taskBuild 'QuotaWidget.apk'), (Join-Path $taskBuild 'aligned.apk'))
Invoke-Checked (Join-Path $JavaHome 'bin\java.exe') @('-jar', (Join-Path $taskTools 'lib\apksigner.jar'), 'verify', '--verbose', (Join-Path $taskBuild 'QuotaWidget.apk'))
Invoke-Checked (Join-Path $taskTools 'zipalign.exe') @('-c', '4', (Join-Path $taskBuild 'QuotaWidget.apk'))
Copy-Item -LiteralPath (Join-Path $taskBuild 'QuotaWidget.apk') -Destination (Join-Path $OutputDirectory 'QuotaWidget.apk') -Force
Write-Output 'Android APK built and verified.'
