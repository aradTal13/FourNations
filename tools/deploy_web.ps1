# Puts the web build on Firebase Hosting and deploys the leaderboard's Firestore rules
# and index. Build first with tools\export_all.ps1 (it makes build\web).
#
#   powershell -ExecutionPolicy Bypass -File tools\deploy_web.ps1          (preview link)
#   powershell -ExecutionPolicy Bypass -File tools\deploy_web.ps1 -Live    (main site)
#
# Default: a PREVIEW CHANNEL ("playtest"). Its address has a random part, e.g.
#   https://<project>--playtest-ab12cd34.web.app
# and it stops working after 30 days (run again to renew). The main <project>.web.app
# site is NOT touched, so it keeps showing Firebase's empty placeholder page.
# -Live publishes to <project>.web.app instead: only do that on purpose (see
# docs/firebase_setup.md, "Keeping it low-visibility").
#
# Needs: the Firebase CLI (npm install -g firebase-tools), logged in with "firebase login".
# The project id is read from data/online.gd (PROJECT_ID), the one place it lives.

param(
	[switch]$Live,
	[string]$Channel = "playtest",
	[string]$Expires = "30d"
)

$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
Set-Location $root

$match = Select-String -Path "data\online.gd" -Pattern '^const PROJECT_ID: String = "([^"]*)"'
$project = if ($match) { $match.Matches[0].Groups[1].Value } else { "" }
if (-not $project) {
	Write-Host "PROJECT_ID is empty in data\online.gd. Fill it in first (docs\firebase_setup.md)." -ForegroundColor Red
	exit 1
}
if (-not (Test-Path "build\web\index.html")) {
	Write-Host "No web build in build\web. Run tools\export_all.ps1 first." -ForegroundColor Red
	exit 1
}
if (-not (Get-Command firebase -ErrorAction SilentlyContinue)) {
	Write-Host "The Firebase CLI isn't installed. Run: npm install -g firebase-tools, then firebase login" -ForegroundColor Red
	exit 1
}

Write-Host "Deploying Firestore rules and index to $project ..."
& firebase deploy --only firestore --project $project
if ($LASTEXITCODE -ne 0) { Write-Host "Firestore deploy failed." -ForegroundColor Red; exit 1 }

if ($Live) {
	Write-Host "Deploying the web build to the LIVE site https://$project.web.app ..." -ForegroundColor Yellow
	& firebase deploy --only hosting --project $project
} else {
	Write-Host "Deploying the web build to preview channel '$Channel' (expires in $Expires) ..."
	& firebase hosting:channel:deploy $Channel --expires $Expires --project $project
}
if ($LASTEXITCODE -ne 0) { Write-Host "Hosting deploy failed." -ForegroundColor Red; exit 1 }

Write-Host ""
Write-Host "Done. Share the link above only with your testers, never publicly." -ForegroundColor Green
