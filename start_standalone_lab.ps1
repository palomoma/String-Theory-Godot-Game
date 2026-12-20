$ErrorActionPreference = "Stop"
Set-Location (Join-Path $PSScriptRoot "python_lab")
& (Join-Path $PSScriptRoot ".venv\Scripts\python.exe") standalone_lab.py
