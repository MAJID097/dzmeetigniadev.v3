# DZ MEETING AI - setup and run (Windows 10/11)
# -NoLocalAI : skip Ollama and local transcription (cloud only)
param([switch]$NoLocalAI)
$ErrorActionPreference = "Stop"
Set-Location $PSScriptRoot

function Step($m) { Write-Host "`n==> $m" -ForegroundColor Cyan }
function Has($c) { [bool](Get-Command $c -ErrorAction SilentlyContinue) }
function Check($m) { if ($LASTEXITCODE -ne 0) { throw "$m failed" } }

if (-not (Has node)) { throw "Install Node.js 22: https://nodejs.org" }

# 1) Settings (the database is embedded, stored in storage\db)
if (-not (Test-Path .env)) { Copy-Item .env.example .env }
if (Get-NetTCPConnection -LocalPort 3000 -State Listen -ErrorAction SilentlyContinue) {
    throw "Port 3000 is in use. Stop the running app first (the database allows one program at a time)."
}

# 2) Node packages and tables
if (-not (Test-Path node_modules\@electric-sql\pglite)) { Step "Installing packages"; npm install; Check "npm install" }
Step "Updating database tables"
npx drizzle-kit push; Check "drizzle-kit push"

# 3) Local AI (optional)
if (-not $NoLocalAI) {
    if (Has ollama) {
        Step "Preparing the Ollama model (large download the first time)"
        $line = Select-String -Path .env -Pattern "^AI_LOCAL_LLM_MODEL=(.+)$" | Select-Object -First 1
        $model = if ($line) { $line.Matches[0].Groups[1].Value.Trim() } else { "qwen3:8b" }
        if (-not $env:OLLAMA_CONTEXT_LENGTH) {
            $env:OLLAMA_CONTEXT_LENGTH = "8192"
            setx OLLAMA_CONTEXT_LENGTH 8192 | Out-Null
            Write-Host "Restart Ollama once so the context setting applies." -ForegroundColor Yellow
        }
        ollama pull $model
        if ($LASTEXITCODE -ne 0) { Write-Warning "Model download failed. Is Ollama running?" }
    } else { Write-Warning "Ollama not found (https://ollama.com). Local minutes will not work." }

    $py = if (Has py) { "py" } elseif (Has python) { "python" } else { $null }
    if ($py) {
        $venvPy = "$PSScriptRoot\local-stt\.venv\Scripts\python.exe"
        if (-not (Test-Path $venvPy)) {
            Step "Creating the Python environment"
            & $py -m venv local-stt\.venv; Check "venv"
        }
        Step "Installing transcription packages"
        & $venvPy -m pip install -q -r local-stt\requirements.txt; Check "pip install"
        if (-not (Get-NetTCPConnection -LocalPort 8001 -State Listen -ErrorAction SilentlyContinue)) {
            Step "Starting the transcription server (new window)"
            $env:HF_HUB_DISABLE_XET = "1"
            Start-Process $venvPy -WorkingDirectory "$PSScriptRoot\local-stt" `
                -ArgumentList "-m uvicorn server:app --host 127.0.0.1 --port 8001"
        }
    } else { Write-Warning "Python not found. Local transcription will not work." }
}

# 4) Build and run the app
Step "Building the app"
npm run build; Check "Build"

Step "Starting http://127.0.0.1:3000  (Ctrl+C to stop)"
Start-Job { Start-Sleep 4; Start-Process "http://127.0.0.1:3000" } | Out-Null
npm run start -- --hostname 127.0.0.1
