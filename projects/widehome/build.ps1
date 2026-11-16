param(
    [Parameter(Mandatory=$true)][string]$SdkPath,
    [string]$BuildToolsVersion = '36.0.0',
    [string]$OutputDirectory = 'build/manual'
)
$ErrorActionPreference = 'Stop'
$projectRoot = $PSScriptRoot
$sdkRoot = (Resolve-Path -LiteralPath $SdkPath).Path
$toolsDir = Join-Path $sdkRoot "build-tools/$BuildToolsVersion"
$androidJar = Join-Path $sdkRoot 'platforms/android-36/android.jar'
if (!(Test-Path -LiteralPath $toolsDir)) { throw "Build Tools $BuildToolsVersion missing: $toolsDir" }
if (!(Test-Path -LiteralPath $androidJar)) { throw "Android API 36 missing: $androidJar" }
foreach ($tool in @('java','javac','jar','keytool')) { if (!(Get-Command $tool -ErrorAction SilentlyContinue)) { throw "JDK 17 or newer required ($tool)" } }
$outputPath = if ([IO.Path]::IsPathRooted($OutputDirectory)) { $OutputDirectory } else { Join-Path $projectRoot $OutputDirectory }
$outputPath = [IO.Path]::GetFullPath($outputPath)
New-Item -ItemType Directory -Path $outputPath -Force | Out-Null
$generated = Join-Path $outputPath 'generated'
$classes = Join-Path $outputPath 'classes'
$dex = Join-Path $outputPath 'dex'
foreach ($p in @($generated,$classes,$dex)) { New-Item -ItemType Directory -Path $p -Force | Out-Null }
function Run-Tool([string]$Exe, [string[]]$ToolArgs) {
    # Relative paths avoid native Android tools' Unicode-path limitations on Windows.
    $workingPath = (Get-Location).Path
    $ToolArgs = @($ToolArgs | ForEach-Object {
        if ([IO.Path]::IsPathFullyQualified($_) -and [IO.Path]::GetPathRoot($_) -eq [IO.Path]::GetPathRoot($workingPath)) {
            [IO.Path]::GetRelativePath($workingPath, $_)
        } else { $_ }
    })
    & $Exe @ToolArgs
    if ($LASTEXITCODE -ne 0) { throw "$Exe exited with $LASTEXITCODE" }
}
$aapt = Join-Path $toolsDir 'aapt2.exe'
$compiled = Join-Path $outputPath 'resources.zip'
$unsigned = Join-Path $outputPath 'unsigned.apk'
$aligned = Join-Path $outputPath 'aligned.apk'
$apk = Join-Path $outputPath 'WideHome-1.0.0.apk'
Run-Tool $aapt @('compile','--dir',(Join-Path $projectRoot 'app/src/main/res'),'-o',$compiled)
# The SDK manifest deliberately has no package attr; Gradle uses namespace. Add it to this temporary manifest.
[xml]$manifest = Get-Content -Raw -LiteralPath (Join-Path $projectRoot 'app/src/main/AndroidManifest.xml')
$manifest.manifest.SetAttribute('package','kr.widehome.settings')
$tempManifest = Join-Path $outputPath 'AndroidManifest.xml'
$manifest.Save($tempManifest)
Run-Tool $aapt @('link','-o',$unsigned,'--manifest',$tempManifest,'-I',$androidJar,'--java',$generated,
    '--min-sdk-version','29','--target-sdk-version','36','--version-code','1','--version-name','1.0.0',$compiled)
$sources = @(Get-ChildItem -LiteralPath (Join-Path $projectRoot 'app/src/main/java'),$generated -Recurse -Filter '*.java' | ForEach-Object { $_.FullName })
Run-Tool 'javac' (@('-encoding','UTF-8','--release','17','-classpath',$androidJar,'-d',$classes)+$sources)
$classJar = Join-Path $outputPath 'classes.jar'
Run-Tool 'jar' @('--create','--file',$classJar,'-C',$classes,'.')
Run-Tool 'java' @('-cp',(Join-Path $toolsDir 'lib/d8.jar'),'com.android.tools.r8.D8','--min-api','29','--lib',$androidJar,'--output',$dex,$classJar)
$oldLocation = Get-Location
try { Set-Location -LiteralPath $dex; Run-Tool 'jar' @('--update','--file',$unsigned,'classes.dex') } finally { Set-Location $oldLocation }
Run-Tool (Join-Path $toolsDir 'zipalign.exe') @('-f','-p','4',$unsigned,$aligned)
$keyPath = Join-Path $outputPath 'local-debug.keystore'
if (!(Test-Path -LiteralPath $keyPath)) {
    Run-Tool 'keytool' @('-genkeypair','-keystore',$keyPath,'-storepass','android','-keypass','android','-alias','androiddebugkey',
        '-keyalg','RSA','-keysize','2048','-validity','10000','-dname','CN=WideHome Local Build, O=Development, C=KR')
}
Run-Tool 'java' @('-jar',(Join-Path $toolsDir 'lib/apksigner.jar'),'sign','--ks',$keyPath,'--ks-key-alias','androiddebugkey',
    '--ks-pass','pass:android','--key-pass','pass:android','--out',$apk,$aligned)
Run-Tool 'java' @('-jar',(Join-Path $toolsDir 'lib/apksigner.jar'),'verify','--verbose',$apk)
Write-Output "APK: $apk"
