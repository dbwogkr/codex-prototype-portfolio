param([Parameter(Mandatory=$true)][string]$App, [switch]$NoOpen)
$ErrorActionPreference = 'Stop'
$stackRoot = 'C:\Users\' + [char]0xc720 + [char]0xc7ac + [char]0xd559 + '\Documents\Codex\Apps\AIStack'
$nodeDir = Join-Path $stackRoot 'runtimes\node\node-v24.21.0-win-x64'
$bunDir = Join-Path $stackRoot 'runtimes\bun\bun-windows-x64'
$env:PATH = "C:\Users\Public\Documents\Codex-AI-Runtime;$nodeDir;$bunDir;$(Join-Path $stackRoot 'runtimes');$env:PATH"
$env:PYTHONUTF8 = '1'
$env:PYTHONIOENCODING = 'utf-8'
$env:UV_CACHE_DIR = Join-Path $stackRoot 'cache\uv'
$env:UV_PYTHON_INSTALL_DIR = Join-Path $stackRoot 'runtimes\python'
$env:UV_PYTHON = '3.12'
$env:HF_HOME = Join-Path $stackRoot 'models\huggingface'
$env:GRADIO_ANALYTICS_ENABLED = 'False'
$env:OMP_NUM_THREADS = '6'
$env:MKL_NUM_THREADS = '6'
$env:OH_CANVAS_SAFE_STATE_DIR = Join-Path $stackRoot 'state\openhands'
$env:OPENCODEX_HOME = Join-Path $stackRoot 'state\opencodex'
$env:CODEX_HOME = Join-Path $stackRoot 'state\opencodex-client'
$modelName = 'qwen3:4b-instruct'

function Ensure-Model {
    try { Invoke-RestMethod 'http://127.0.0.1:11434/api/version' -TimeoutSec 3 | Out-Null }
    catch {
        $env:OLLAMA_HOST = '127.0.0.1:11434'
        $env:OLLAMA_MODELS = Join-Path $stackRoot 'models\ollama'
        $env:OLLAMA_KEEP_ALIVE = '2m'
        Start-Process (Join-Path $stackRoot 'runtimes\ollama\ollama.exe') -ArgumentList 'serve' -WindowStyle Hidden -RedirectStandardOutput (Join-Path $stackRoot 'logs\ollama.out.log') -RedirectStandardError (Join-Path $stackRoot 'logs\ollama.err.log')
        Start-Sleep -Seconds 3
    }
    $tags = Invoke-RestMethod 'http://127.0.0.1:11434/api/tags' -TimeoutSec 10
    if ($tags.models.name -notcontains $modelName) {
        & (Join-Path $stackRoot 'runtimes\ollama\ollama.exe') create $modelName -f (Join-Path $stackRoot 'config\qwen3-instruct.Modelfile')
        if ($LASTEXITCODE -ne 0) { throw 'Local model download failed.' }
    }
}

function Start-Web([string]$Name, [string]$Exe, [string]$Arguments, [string]$Directory, [string]$Url, [string]$Health) {
    $ready = $false
    try { $reply = Invoke-WebRequest $Health -UseBasicParsing -TimeoutSec 3; $ready = $reply.StatusCode -eq 200 } catch {}
    if (-not $ready) {
        $process = Start-Process -FilePath $Exe -ArgumentList $Arguments -WorkingDirectory $Directory -WindowStyle Hidden -PassThru -RedirectStandardOutput (Join-Path $stackRoot "logs\$Name.out.log") -RedirectStandardError (Join-Path $stackRoot "logs\$Name.err.log")
        $process.Id | Set-Content -LiteralPath (Join-Path $stackRoot "state\$Name.pid")
        for ($attempt=0; $attempt -lt 180; $attempt++) {
            if ($process.HasExited -and $Name -ne 'hyperframes') { throw "$Name stopped. See $(Join-Path $stackRoot "logs\$Name.err.log")" }
            try { $reply = Invoke-WebRequest $Health -UseBasicParsing -TimeoutSec 2; if ($reply.StatusCode -eq 200) { $ready=$true; break } } catch {}
            Start-Sleep -Seconds 1
        }
    }
    if (-not $ready) { throw "$Name is still starting. Check its log and retry the shortcut." }
    if (-not $NoOpen) { Start-Process $Url }
}

function Docker-Command {
    $candidates = @(
        (Join-Path $env:LOCALAPPDATA 'Programs\DockerDesktop\resources\bin\docker.exe'),
        'C:\Program Files\Docker\Docker\resources\bin\docker.exe'
    )
    foreach ($candidate in $candidates) { if (Test-Path -LiteralPath $candidate) { return $candidate } }
    throw 'Docker Desktop is not installed.'
}

function Ensure-Docker {
    $script:dockerExe = Docker-Command
    & $script:dockerExe info *> $null
    if ($LASTEXITCODE -ne 0) {
        $desktop = Join-Path $env:LOCALAPPDATA 'Programs\DockerDesktop\Docker Desktop.exe'
        if (-not (Test-Path -LiteralPath $desktop)) { $desktop='C:\Program Files\Docker\Docker\Docker Desktop.exe' }
        Start-Process -FilePath $desktop -WindowStyle Hidden
        for ($attempt=0; $attempt -lt 120; $attempt++) {
            Start-Sleep -Seconds 2
            & $script:dockerExe info *> $null
            if ($LASTEXITCODE -eq 0) { return }
        }
        throw 'Docker needs WSL 2. Complete Windows setup/restart, then retry.'
    }
}

switch ($App) {
    'TradingAgents' {
        Ensure-Model
        Set-Location (Join-Path $stackRoot 'repos\TradingAgents')
        & '.\.venv\Scripts\python.exe' -m cli.main
    }
    'LibreChat' {
        Ensure-Model; Ensure-Docker
        $repo=Join-Path $stackRoot 'repos\LibreChat'
        & $script:dockerExe compose --project-directory $repo -f (Join-Path $repo 'docker-compose.yml') -f (Join-Path $stackRoot 'config\librechat.override.yml') up -d api meilisearch
        if ($LASTEXITCODE -ne 0) { throw 'LibreChat container startup failed.' }
        $ready=$false
        for ($attempt=0; $attempt -lt 180; $attempt++) {
            try { $reply=Invoke-WebRequest 'http://127.0.0.1:3080/health' -UseBasicParsing -TimeoutSec 3; if ($reply.StatusCode -eq 200) {$ready=$true;break} } catch {}
            Start-Sleep -Seconds 1
        }
        if (-not $ready) { throw 'LibreChat is still starting. Check Docker container logs.' }
        if (-not $NoOpen) { Start-Process 'http://localhost:3080' }
    }
    'HyperFrames' {
        $repo=Join-Path $stackRoot 'hyperframes-demo'
        $cli=Join-Path $stackRoot 'packages\node_modules\hyperframes\bin\hyperframes.mjs'
        Start-Web 'hyperframes' (Join-Path $nodeDir 'node.exe') ('"'+$cli+'" preview --port 3005') $repo 'http://127.0.0.1:3005' 'http://127.0.0.1:3005'
    }
    'GenOffice' {
        Ensure-Model
        Start-Process -FilePath (Join-Path $env:LOCALAPPDATA 'Programs\GenOffice\GenOffice.exe')
    }
    'MoneyPrinterTurbo' {
        Ensure-Model
        $repo=Join-Path $stackRoot 'repos\MoneyPrinterTurbo'
        Start-Web 'moneyprinter' (Join-Path $repo '.venv\Scripts\python.exe') '-m streamlit run webui/Main.py --server.address 127.0.0.1 --server.port 8501 --server.headless true --browser.gatherUsageStats false' $repo 'http://127.0.0.1:8501' 'http://127.0.0.1:8501/_stcore/health'
    }
    'opencodex' {
        Ensure-Model
        $cli=Join-Path $stackRoot 'packages\node_modules\@bitkyc08\opencodex\src\cli\index.ts'
        Start-Web 'opencodex' (Join-Path $bunDir 'bun.exe') ('"'+$cli+'" start --socks5-off --port 10100') $stackRoot 'http://127.0.0.1:10100' 'http://127.0.0.1:10100/healthz'
    }
    'VoxCPM' {
        $repo=Join-Path $stackRoot 'repos\VoxCPM'
        $model=Join-Path $stackRoot 'models\VoxCPM2'
        if (-not (Test-Path -LiteralPath (Join-Path $model 'config.json'))) { throw 'VoxCPM model files are not ready. See setup status.' }
        $wrapper=Join-Path $PSScriptRoot 'voxcpm_cpu.py'
        Start-Web 'voxcpm' (Join-Path $repo '.venv\Scripts\python.exe') ('"'+$wrapper+'"') $repo 'http://127.0.0.1:8808' 'http://127.0.0.1:8808/config'
    }
    'OpenHands' {
        Ensure-Model
        Set-Location (Join-Path $stackRoot 'projects')
        $cli=Join-Path $stackRoot 'openhands\node_modules\@openhands\agent-canvas\bin\agent-canvas.mjs'
        Start-Web 'openhands' 'C:\Users\Public\Documents\Codex-AI-Runtime\node.exe' ('"'+$cli+'" --host 127.0.0.1 --port 8010') (Join-Path $stackRoot 'projects') 'http://127.0.0.1:8010' 'http://127.0.0.1:8010'
    }
    'agent-skills' {
        Start-Process -FilePath (Join-Path $PSScriptRoot 'README.html')
    }
    'OpenBot' {
        Set-Location (Join-Path $stackRoot 'repos\OpenBot')
        $text=Get-Content -LiteralPath '.env' -Raw
        if ($text -notmatch '(?m)^INTELLIGENCE_API_KEY=.+$') { throw 'OpenBot needs a free CopilotKit project connection. Use the OpenBot account-setup instructions.' }
        Ensure-Model; Ensure-Docker
        $git=(Get-Command git.exe -ErrorAction Stop).Source
        $gitRoot=Split-Path (Split-Path $git)
        $bash=Join-Path $gitRoot 'bin\bash.exe'
        if (-not (Test-Path -LiteralPath $bash)) { $bash=Join-Path $gitRoot 'usr\bin\bash.exe' }
        if (-not (Test-Path -LiteralPath $bash)) { throw 'Git Bash is required to start OpenBot.' }
        $env:PATH="$(Split-Path $script:dockerExe);$env:PATH"
        & $bash scripts/start.sh
        if ($LASTEXITCODE -ne 0) { throw 'OpenBot startup failed. See its .logs folder.' }
        if (-not $NoOpen) { Start-Process 'http://localhost:3010' }
    }
    default { throw "Unknown app: $App" }
}
