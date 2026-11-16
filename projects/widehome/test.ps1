$ErrorActionPreference = 'Stop'
$testOutput = Join-Path $PSScriptRoot 'build/tests'
New-Item -ItemType Directory -Path $testOutput -Force | Out-Null
& javac -encoding UTF-8 -d $testOutput (Join-Path $PSScriptRoot 'app/src/main/java/kr/widehome/settings/LayoutPlan.java') (Join-Path $PSScriptRoot 'tests/LayoutPlanCheck.java')
if ($LASTEXITCODE -ne 0) { throw 'Compilation failed' }
& java -cp $testOutput kr.widehome.settings.LayoutPlanCheck
if ($LASTEXITCODE -ne 0) { throw 'Tests failed' }
