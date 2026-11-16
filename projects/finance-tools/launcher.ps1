$ErrorActionPreference = 'Stop'
$env:PYTHONUTF8 = '1'
$env:PYTHONIOENCODING = 'utf-8'
$root = $PSScriptRoot
$python = Join-Path $root '.venv\Scripts\python.exe'
$docker = 'C:\Program Files\Docker\Docker\resources\bin\docker.exe'
if (!(Test-Path $docker)) { $docker = Join-Path $env:LOCALAPPDATA 'Programs\DockerDesktop\resources\bin\docker.exe' }
$compose = Join-Path $root 'erpnext\compose.yml'
function Run-Python($arguments) {
    if (!(Test-Path $python)) { throw 'Python environment is missing. Run setup.ps1 first.' }
    & $python @arguments
    if ($LASTEXITCODE -ne 0) { throw "Python command failed ($LASTEXITCODE)." }
}
function Docker-Ready {
    if (!(Test-Path $docker)) { throw 'Docker Desktop is missing. Run INSTALL-ERP.cmd, reboot if requested, and open Docker Desktop.' }
    & $docker info *> $null
    if ($LASTEXITCODE -ne 0) { throw 'Docker is not ready. Open Docker Desktop and wait for the engine. Windows may need a reboot.' }
}
while ($true) {
    Write-Host "`n=== Finance Tools ===`n1. Tabula PDF tables (browser)`n2. PDF -> CSV / XLSX`n3. Excel automation demo (xlwings)`n4. OpenBB terminal`n5. Start ERPNext`n6. Stop ERPNext`n7. Diagnostics`n8. ERPNext backup`n0. Exit"
    $choice = Read-Host 'Choose'
    try {
        switch ($choice) {
            '1' {
                $jar = Join-Path $root 'tabula\tabula\tabula.jar'
                $portableJava = Get-ChildItem (Join-Path $root 'runtime') -Recurse -Filter java.exe -ErrorAction SilentlyContinue | Select-Object -First 1
                if (!$portableJava) { throw 'Tabula needs its bundled Java 8 runtime. Run setup.ps1.' }
                $java = $portableJava.FullName
                $env:TABULA_DATA_DIR = Join-Path $root 'tabula\data'
                $cache = Join-Path $env:PUBLIC 'Documents\ESTsoft\CreatorTemp\finance-tabula-01a115b8'
                New-Item -ItemType Directory -Force $cache | Out-Null
                $javaArgs = @('-Dfile.encoding=utf-8',('"-Djava.io.tmpdir=' + $cache + '"'),'-Xms256M','-Xmx1024M','-Dwarbler.port=8081','-Dwarbler.host=127.0.0.1','-Dtabula.openBrowser=false','-jar',('"' + $jar + '"'))
                try { $ready = (Invoke-WebRequest 'http://127.0.0.1:8081' -UseBasicParsing -TimeoutSec 2).StatusCode -eq 200 } catch { $ready = $false }
                if (!$ready) {
                    $process = Start-Process -FilePath $java -ArgumentList $javaArgs -PassThru -WindowStyle Hidden -RedirectStandardOutput (Join-Path $root 'logs\tabula.out.log') -RedirectStandardError (Join-Path $root 'logs\tabula.err.log')
                    $process.Id | Set-Content (Join-Path $root 'logs\tabula.pid')
                    for ($i=0; $i -lt 180; $i++) {
                        if ($process.HasExited) { throw 'Tabula stopped. See logs/tabula.err.log.' }
                        try { $ready = (Invoke-WebRequest 'http://127.0.0.1:8081' -UseBasicParsing -TimeoutSec 2).StatusCode -eq 200 } catch { $ready = $false }
                        if ($ready) { break }; Start-Sleep -Seconds 1
                    }
                    if (!$ready) { throw 'Tabula is still starting. See logs, then retry.' }
                }
                Start-Process 'http://127.0.0.1:8081'
            }
            '2' {
                $pdf = (Read-Host 'PDF file path').Trim('"')
                Run-Python @((Join-Path $root 'pdf_to_excel.py'), $pdf)
            }
            '3' { Run-Python @((Join-Path $root 'excel_demo.py')) }
            '4' { & (Join-Path $root '.venv\Scripts\openbb.exe') -i; if ($LASTEXITCODE -ne 0) { throw 'OpenBB failed to start.' } }
            '5' {
                Docker-Ready
                & $docker compose -p finance-erp -f $compose up -d
                if ($LASTEXITCODE -ne 0) { throw 'ERPNext container startup failed.' }
                Write-Host 'First startup can take several minutes. Waiting for the login page...'
                $ready = $false
                for ($i=0; $i -lt 180; $i++) {
                    try { $ready = (Invoke-WebRequest 'http://127.0.0.1:8080/login' -UseBasicParsing -TimeoutSec 3).StatusCode -eq 200 } catch { $ready = $false }
                    if ($ready) { break }; Start-Sleep -Seconds 3
                }
                if (!$ready) { & $docker compose -p finance-erp -f $compose logs --tail 50 create-site; throw 'ERPNext is not ready yet. Check the log above.' }
                Write-Host 'Login: Administrator. Password: erpnext/credentials.txt'
                Start-Process 'http://127.0.0.1:8080'
            }
            '6' { Docker-Ready; & $docker compose -p finance-erp -f $compose stop }
            '7' { Run-Python @((Join-Path $root 'diagnostics.py')); if (Test-Path $docker) { & $docker info; & $docker compose -p finance-erp -f $compose ps } }
            '8' {
                Docker-Ready
                & $docker compose -p finance-erp -f $compose exec -T backend bench --site frontend backup --with-files
                if ($LASTEXITCODE -ne 0) { throw 'Backup failed.' }
                $backup = Join-Path $root ('backups\' + (Get-Date -Format 'yyyyMMdd-HHmmss'))
                New-Item -ItemType Directory -Force $backup | Out-Null
                & $docker compose -p finance-erp -f $compose cp 'backend:/home/frappe/frappe-bench/sites/frontend/private/backups/.' $backup
                if ($LASTEXITCODE -ne 0) { throw 'Backup copy failed.' }
                Write-Host "Backup saved: $backup"
            }
            '0' { exit 0 }
            default { Write-Host 'Choose 0-8.' }
        }
    } catch { Write-Host $_.Exception.Message -ForegroundColor Red }
}
