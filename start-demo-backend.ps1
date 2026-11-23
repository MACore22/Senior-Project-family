# Local demo only; run from any directory in PowerShell.
$ErrorActionPreference = 'Stop'
$repo = $PSScriptRoot
$python = Join-Path $env:LOCALAPPDATA 'Programs\Python\Python312\python.exe'
if (-not (Test-Path $python)) { throw 'Python 3.12 was not found at the expected location.' }
$env:FIRASAH_DEMO = '1'
$env:DATABASE_URL = 'sqlite:///./firasah-demo.db'
$env:COOKIE_SECURE = '0'
$bytes = New-Object byte[] 32
$rng = [Security.Cryptography.RandomNumberGenerator]::Create(); $rng.GetBytes($bytes); $rng.Dispose()
$env:SECRET_KEY = [Convert]::ToBase64String($bytes)
Push-Location (Join-Path $repo 'backend')
try {
  & $python -m alembic upgrade head
  if ($LASTEXITCODE -ne 0) { throw 'Database migration failed.' }
  & $python seed_demo.py
  if ($LASTEXITCODE -ne 0) { throw 'Demo seed failed.' }
  & $python -m uvicorn main:app --host 127.0.0.1 --port 8000
} finally { Pop-Location }
