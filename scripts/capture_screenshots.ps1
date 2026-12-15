<#
.SYNOPSIS
  Captures numbered Golden PNG screenshots for all Knect Mobile screens
  using realistic fictional sample data.
.DESCRIPTION
  Runs test/screenshots/app_screenshots_capture_test.dart with
  KNECT_CAPTURE_SCREENSHOTS=1 and outputs numbered PNG files into
  docs/screenshots/.
#>
$ErrorActionPreference = 'Stop'

$repoRoot = Split-Path -Parent $PSScriptRoot
Push-Location $repoRoot
try {
    $env:KNECT_CAPTURE_SCREENSHOTS = '1'
    Write-Host "Running Knect Mobile automated screenshot capture..." -ForegroundColor Cyan
    flutter test test/screenshots/app_screenshots_capture_test.dart --reporter expanded
    if ($LASTEXITCODE -ne 0) {
        throw "Screenshot capture test failed with exit code $LASTEXITCODE."
    }

    $outDir = Join-Path $repoRoot 'docs\screenshots'
    $pngs = Get-ChildItem -Path $outDir -Filter '*.png' | Sort-Object Name
    Write-Host ""
    Write-Host "Captured $($pngs.Count) screenshots in ${outDir}:" -ForegroundColor Green
    foreach ($file in $pngs) {
        $kb = [Math]::Round($file.Length / 1KB, 1)
        Write-Host ("  {0} ({1} KB)" -f $file.Name, $kb)
    }
}
finally {
    Remove-Item Env:KNECT_CAPTURE_SCREENSHOTS -ErrorAction SilentlyContinue
    Pop-Location
}
