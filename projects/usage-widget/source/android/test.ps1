param([string]$JsonJar, [string]$JavaHome)
$ErrorActionPreference = 'Stop'
$taskWorkspace = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..\..\..\..'))
if (!$JsonJar) { $JsonJar = Join-Path $taskWorkspace 'work\json-20250517.jar' }
if (!$JavaHome) { $JavaHome = Split-Path (Split-Path (Get-Command javac).Source) }
$taskTestBuild = Join-Path $taskWorkspace 'work\android-tests'
New-Item -ItemType Directory -Path $taskTestBuild -Force | Out-Null
$taskTestSources = @((Get-ChildItem -LiteralPath (Join-Path $PSScriptRoot 'tests') -Filter '*.java' -Recurse).FullName) + @((Join-Path $PSScriptRoot 'java\local\quota\widget\Store.java'))
& (Join-Path $JavaHome 'bin\javac.exe') -encoding UTF-8 -classpath $JsonJar -d $taskTestBuild @taskTestSources
if ($LASTEXITCODE -ne 0) { throw 'Android test compilation failed' }
& (Join-Path $JavaHome 'bin\java.exe') -cp ($taskTestBuild + ';' + $JsonJar) local.quota.widget.StoreTest
if ($LASTEXITCODE -ne 0) { throw 'Android protocol test failed' }
