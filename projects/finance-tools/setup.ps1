$ErrorActionPreference = 'Stop'
$env:PYTHONUTF8 = '1'
$env:PYTHONIOENCODING = 'utf-8'
$ProgressPreference = 'SilentlyContinue'
$root = $PSScriptRoot
$python = Join-Path $root '.venv\Scripts\python.exe'
if (!(Test-Path $python)) {
    & python -m venv (Join-Path $root '.venv')
    if ($LASTEXITCODE -ne 0) { throw 'Install Python 3.13 and try again.' }
}
& $python -m pip install -r (Join-Path $root 'requirements.txt')
if ($LASTEXITCODE -ne 0) { throw 'Python package installation failed.' }
$jar = Join-Path $root 'tabula\tabula\tabula.jar'
if (!(Test-Path $jar)) {
    $archive = Join-Path $root 'tabula\tabula-download.zip'
    Invoke-WebRequest 'https://github.com/tabulapdf/tabula/releases/download/v1.2.1/tabula-jar-1.2.1.zip' -OutFile $archive -UseBasicParsing
    Expand-Archive -LiteralPath $archive -DestinationPath (Join-Path $root 'tabula') -Force
}
$runtimeDir = Join-Path $root 'runtime'
$portableJava = Get-ChildItem $runtimeDir -Recurse -Filter java.exe -ErrorAction SilentlyContinue | Select-Object -First 1
if (!$portableJava) {
    New-Item -ItemType Directory -Force $runtimeDir | Out-Null
    $runtime = Invoke-RestMethod 'https://api.adoptium.net/v3/assets/latest/8/hotspot?architecture=x64&image_type=jre&os=windows&vendor=eclipse'
    $package = $runtime[0].binary.package
    $runtimeZip = Join-Path $runtimeDir 'java8-download.zip'
    Invoke-WebRequest $package.link -OutFile $runtimeZip -UseBasicParsing
    if ((Get-FileHash $runtimeZip -Algorithm SHA256).Hash.ToLowerInvariant() -ne $package.checksum) { throw 'JRE download checksum mismatch.' }
    Expand-Archive -LiteralPath $runtimeZip -DestinationPath $runtimeDir -Force
}
& $python (Join-Path $root 'diagnostics.py')
