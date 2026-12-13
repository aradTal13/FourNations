# Builds the game for Windows, macOS AND the web, and makes one zip per platform.
# Always use this script for builds (see CLAUDE.md, "Build and share").
#
# Run from anywhere:  powershell -ExecutionPolicy Bypass -File tools\export_all.ps1
#
# Steps: read the version from project.godot, export Windows, macOS and Web, then zip
#   build\FourNations-v<version>-windows.zip  (FourNations.exe + README.txt)
#   build\FourNations-v<version>-mac.zip      (FourNations.app + README.txt)
#   build\FourNations-v<version>-web.zip      (the build\web folder + README.txt)
# build\web is also what tools\deploy_web.ps1 puts on Firebase Hosting.
# If any export fails, it stops with an error and removes this run's outputs, so it
# never leaves only some platforms built.
# Needs: godot on PATH with the 4.7.2 Windows, macOS and Web (web_nothreads_*) export
# templates, and Python 3 (already used by tools/make_art.py) for the Mac zip.

$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
Set-Location $root

# --- a. version --------------------------------------------------------------
$match = Select-String -Path "project.godot" -Pattern '^config/version="([^"]+)"'
if (-not $match) { throw "No config/version found in project.godot." }
$version = $match.Matches[0].Groups[1].Value

$build = Join-Path $root "build"
$readme = Join-Path $build "README.txt"
$exe = Join-Path $build "FourNations.exe"
$macExport = Join-Path $build "FourNations-macos-export.zip"
$winZip = Join-Path $build "FourNations-v$version-windows.zip"
$macZip = Join-Path $build "FourNations-v$version-mac.zip"
$web = Join-Path $build "web"
$webIndex = Join-Path $web "index.html"
$webZip = Join-Path $build "FourNations-v$version-web.zip"
$outputs = @($exe, $macExport, $winZip, $macZip, $webZip)

New-Item -ItemType Directory -Force $build | Out-Null
if (-not (Test-Path $readme)) { throw "build\README.txt is missing; it goes into both zips." }

function Remove-Outputs {
	foreach ($f in $outputs) { if (Test-Path $f) { Remove-Item $f -Force } }
	# Empty build\web rather than delete it, so a local test server in it can't block this.
	if (Test-Path $web) { Get-ChildItem $web -Force | Remove-Item -Recurse -Force }
}

function Fail($message) {
	Remove-Outputs
	Write-Host ""
	Write-Host "BUILD FAILED: $message" -ForegroundColor Red
	Write-Host "Nothing was left in build\ for any platform." -ForegroundColor Red
	exit 1
}

# Runs one Godot export and checks it really produced the file.
function Export-Preset($preset, $path) {
	Write-Host "Exporting $preset ..."
	$old = $ErrorActionPreference
	$ErrorActionPreference = "Continue"   # Godot writes progress to stderr
	$log = & godot --headless --path . --export-release $preset $path 2>&1 | Out-String
	$code = $LASTEXITCODE
	$ErrorActionPreference = $old
	$errors = ($log -split "`n") | Where-Object { $_ -match "^\s*(ERROR|SCRIPT ERROR)" }
	if ($code -ne 0 -or -not (Test-Path $path) -or $errors) {
		Write-Host $log
		Fail "the $preset export failed (exit code $code)."
	}
}

# Zips files, retrying while Windows briefly locks a fresh exe (antivirus scan).
function New-Zip($files, $path) {
	for ($i = 0; $i -lt 10; $i++) {
		try {
			if (Test-Path $path) { Remove-Item $path -Force }
			Compress-Archive -Path $files -DestinationPath $path -CompressionLevel Optimal
			return
		} catch {
			Start-Sleep -Seconds 2
		}
	}
	Fail "could not create $path."
}

Write-Host "Four Nations v$version - building Windows, macOS and Web"
Remove-Outputs

# --- b. Windows, c. macOS, d. Web ------------------------------------------------
Export-Preset "Windows Desktop" $exe
Export-Preset "macOS" $macExport
New-Item -ItemType Directory -Force $web | Out-Null
Export-Preset "Web" $webIndex
foreach ($part in @("index.js", "index.wasm", "index.pck")) {
	if (-not (Test-Path (Join-Path $web $part))) { Fail "the Web export is missing $part." }
}
# Ask search engines not to list the page (it is only for invited testers).
Set-Content -Path (Join-Path $web "robots.txt") -Value "User-agent: *`nDisallow: /" -Encoding ascii

# --- e. zips (only once every export succeeded) ---------------------------------
New-Zip @($exe, $readme) $winZip

$python = Get-Command python -ErrorAction SilentlyContinue
if (-not $python) { $python = Get-Command py -ErrorAction SilentlyContinue }
if (-not $python) { Fail "Python 3 is needed to build the Mac zip (keeps the app executable)." }
& $python.Source -I (Join-Path $PSScriptRoot "pack_mac_zip.py") $macExport $macZip $readme "FourNations.app"
if ($LASTEXITCODE -ne 0) { Fail "packing the Mac zip failed." }
Remove-Item $macExport -Force

New-Zip @((Join-Path $web "*"), $readme) $webZip

# --- f. summary -----------------------------------------------------------------
Write-Host ""
Write-Host "Done. All three platforms built (build\web is ready for tools\deploy_web.ps1):" -ForegroundColor Green
foreach ($z in @($winZip, $macZip, $webZip)) {
	$item = Get-Item $z
	Write-Host ("  {0}  {1:N1} MB" -f $item.Name, ($item.Length / 1MB))
}
