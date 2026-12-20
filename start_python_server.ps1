$ErrorActionPreference = "Stop"
Set-Location (Join-Path $PSScriptRoot "python_lab")
& (Join-Path $PSScriptRoot ".venv\Scripts\python.exe") -m thermo_engine.server --host 127.0.0.1 --port 8765
