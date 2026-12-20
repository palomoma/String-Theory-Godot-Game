$ErrorActionPreference = "Stop"
$godot = "C:\Users\andre\New folder\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64.exe"
$project = Join-Path $PSScriptRoot "godot_project"
& $godot --path $project
