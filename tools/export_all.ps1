# Builds the game for Windows AND macOS and makes one download zip per platform.
# Always use this script for builds (see CLAUDE.md, "Build and share").
#
# Run from anywhere:  powershell -ExecutionPolicy Bypass -File tools\export_all.ps1
#
# Steps: read the version from project.godot, export Windows, export macOS, then zip
#   build\FourNations-v<version>-windows.zip  (FourNations.exe + README.txt)
#   build\FourNations-v<version>-mac.zip      (FourNations.app + README.txt)
# If either export fails, it stops with an error and removes this run's outputs, so it
# never leaves only one platform built.
# Needs: godot on PATH with the 4.7.2 Windows + macOS export templates, and Python 3
# (already used by tools/make_art.py) for the Mac zip.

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
$outputs = @($exe, $macExport, $winZip, $macZip)

New-Item -ItemType Directory -Force $build | Out-Null
if (-not (Test-Path $readme)) { throw "build\README.txt is missing; it goes into both zips." }

function Remove-Outputs {
	foreach ($f in $outputs) { if (Test-Path $f) { Remove-Item $f -Force } }
}

function Fail($message) {
	Remove-Outputs
	Write-Host ""
	Write-Host "BUILD FAILED: $message" -ForegroundColor Red
	Write-Host "Nothing was left in build\ for either platform." -ForegroundColor Red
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

Write-Host "Four Nations v$version - building Windows and macOS"
Remove-Outputs

# --- b. Windows, c. macOS ------------------------------------------------------
Export-Preset "Windows Desktop" $exe
Export-Preset "macOS" $macExport

# --- d. zips (only once both exports succeeded) ---------------------------------
New-Zip @($exe, $readme) $winZip

$python = Get-Command python -ErrorAction SilentlyContinue
if (-not $python) { $python = Get-Command py -ErrorAction SilentlyContinue }
if (-not $python) { Fail "Python 3 is needed to build the Mac zip (keeps the app executable)." }
& $python.Source -I (Join-Path $PSScriptRoot "pack_mac_zip.py") $macExport $macZip $readme "FourNations.app"
if ($LASTEXITCODE -ne 0) { Fail "packing the Mac zip failed." }
Remove-Item $macExport -Force

# --- f. summary -----------------------------------------------------------------
Write-Host ""
Write-Host "Done. Both platforms built:" -ForegroundColor Green
foreach ($z in @($winZip, $macZip)) {
	$item = Get-Item $z
	Write-Host ("  {0}  {1:N1} MB" -f $item.Name, ($item.Length / 1MB))
}
