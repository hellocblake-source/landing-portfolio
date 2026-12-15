# Publish changes: show what will go public, ask for confirmation, commit and push.
# GitHub Pages rebuilds in 1-2 minutes.
#   powershell -ExecutionPolicy Bypass -File .\update.ps1
#   powershell -ExecutionPolicy Bypass -File .\update.ps1 -Message "Update salon page"
param([string]$Message = "")

$ErrorActionPreference = "Stop"
Set-Location -Path $PSScriptRoot

if (-not (Test-Path ".git")) { Write-Host "Run publish.ps1 first."; exit 1 }

git add -A
git diff --cached --quiet
if ($LASTEXITCODE -eq 0) { Write-Host "No changes to publish."; exit 0 }

Write-Host "Changes that will be PUBLISHED:"
git status --short

$files = git diff --cached --name-only
$risky = $files | Where-Object { $_ -match '^agents/' -or $_ -match '\.(env|key|pem|zip|log|bak)$' -or $_ -match '(^|/)\.env' }
if ($risky) {
  Write-Host ""
  Write-Host "STOP: private-looking files are staged:" -ForegroundColor Red
  $risky | ForEach-Object { Write-Host "  $_" -ForegroundColor Red }
  git reset | Out-Null
  exit 1
}

$answer = Read-Host "Publish these changes? Type yes to continue"
if ($answer -ne "yes") { git reset | Out-Null; Write-Host "Cancelled."; exit 0 }

if ([string]::IsNullOrWhiteSpace($Message)) { $Message = "Update " + (Get-Date -Format "yyyy-MM-dd HH:mm") }
git commit -m $Message
git push

$url = (git remote get-url origin) -replace "\.git$", ""
Write-Host "Pushed. Live site updates in 1-2 minutes."
Write-Host $url
