# First-time publish to GitHub Pages. Run in PowerShell from the site folder:
#   powershell -ExecutionPolicy Bypass -File .\publish.ps1
# Optional: -RepoName my-portfolio
param([string]$RepoName = "landing-portfolio")

$ErrorActionPreference = "Stop"
Set-Location -Path $PSScriptRoot

function Have($cmd) { return [bool](Get-Command $cmd -ErrorAction SilentlyContinue) }

# Run a native command silently and return its exit code (stderr output must not stop the script)
function Quiet([scriptblock]$sb) {
  $old = $ErrorActionPreference
  $ErrorActionPreference = "Continue"
  try { & $sb *> $null } catch {}
  $code = $LASTEXITCODE
  $ErrorActionPreference = $old
  return $code
}

# 1. Install git and GitHub CLI if missing
if (-not (Have "git")) {
  Write-Host "Installing Git..."
  winget install --id Git.Git -e --source winget --accept-package-agreements --accept-source-agreements
}
if (-not (Have "gh")) {
  Write-Host "Installing GitHub CLI..."
  winget install --id GitHub.cli -e --source winget --accept-package-agreements --accept-source-agreements
}
if (-not (Have "git") -or -not (Have "gh")) {
  Write-Host ""
  Write-Host "Git or gh was just installed but is not on PATH in this window."
  Write-Host "Close PowerShell, open a new one and run this script again."
  exit 0
}

# 2. Log in to GitHub (opens a browser once). Token is stored by Windows Credential Manager.
if ((Quiet { gh auth status }) -ne 0) { gh auth login --web --git-protocol https }
gh auth setup-git

# 3. Local repository
if (-not (Test-Path ".git")) { git init -b main }

# Use the private GitHub noreply address so your real e-mail does not end up in commit history
$owner = (gh api user --jq .login).Trim()
$uid = (gh api user --jq .id).Trim()
git config user.name $owner
git config user.email "$uid+$owner@users.noreply.github.com"

git add -A

# 4. Safety check: show exactly what will become public and stop if something looks wrong
$files = git diff --cached --name-only
Write-Host ""
Write-Host "Files that will be PUBLISHED:"
$files | ForEach-Object { Write-Host "  $_" }
$risky = $files | Where-Object { $_ -match '^agents/' -or $_ -match '\.(env|key|pem|zip|log|bak)$' -or $_ -match '(^|/)\.env' }
if ($risky) {
  Write-Host ""
  Write-Host "STOP: private-looking files are staged:" -ForegroundColor Red
  $risky | ForEach-Object { Write-Host "  $_" -ForegroundColor Red }
  git reset | Out-Null
  exit 1
}
Write-Host ""
$answer = Read-Host "Publish these files to a PUBLIC repository? Type yes to continue"
if ($answer -ne "yes") { git reset | Out-Null; Write-Host "Cancelled."; exit 0 }

git diff --cached --quiet
if ($LASTEXITCODE -ne 0) { git commit -m "Initial commit: landing portfolio (6 niches, 12 pages)" }

# 5. Create the GitHub repo and push
if ((Quiet { gh repo view "$owner/$RepoName" }) -ne 0) {
  gh repo create "$owner/$RepoName" --public --source . --remote origin --push
} else {
  if (-not (git remote | Select-String -Quiet "^origin$")) { git remote add origin "https://github.com/$owner/$RepoName.git" }
  git push -u origin main
}

# 6. Turn on GitHub Pages (branch main, root)
if ((Quiet { gh api -X POST "repos/$owner/$RepoName/pages" -f "source[branch]=main" -f "source[path]=/" }) -ne 0) {
  Quiet { gh api -X PUT "repos/$owner/$RepoName/pages" -f "source[branch]=main" -f "source[path]=/" } | Out-Null
}

Write-Host ""
Write-Host "Done. The site will be live in 1-2 minutes at:"
Write-Host "  https://$owner.github.io/$RepoName/"
